"""Exploratory isolation audit. Writes metrics only, never replaces the deployed model."""
import json
import numpy as np
import pandas as pd
import lightgbm as lgb
from train_segment_speed import OUT, expected, NAMES
from simulator import expected_seconds

data = pd.read_csv(OUT.parent/'osrm_predictions.csv')
parts = json.loads((OUT/'audit_profiles.json').read_text())
roads = pd.read_csv(OUT/'training_speeds.csv')
assert roads.label_source.eq('synthetic').all()
assert roads.groupby('road_id').split.nunique().max() == 1
assert len(parts) == len(data) == 160 and data.route_id.nunique() == 40
assert not data.duplicated(['route_id','departure_at']).any()
edges = {}
for name in data.route_id.unique():
    route = json.loads((OUT.parent/'osrm_routes'/f'{name}.json').read_text())['routes'][0]
    nodes = route['legs'][0]['annotation']['nodes']
    edges[name] = {f'{min(a,b)}:{max(a,b)}' for a,b in zip(nodes,nodes[1:])}
excluded = set.union(*edges.values())
learn = set(roads[roads.split != 'test'].road_id)
data['overlap'] = data.route_id.map(lambda name: len(edges[name] & learn))
print('exclusions', roads[roads.road_id.isin(excluded)].groupby('split').road_id.nunique().to_dict())
train = roads[(roads.split == 'train') & ~roads.road_id.isin(excluded)]
assert set(train.road_id).isdisjoint(excluded)
# Same fixed tree count and parameters as the deployed winner. No tuning on these routes.
def fit(frame, leaves=31, depth=6, val=None):
    model = lgb.LGBMRegressor(n_estimators=360, learning_rate=.06, num_leaves=leaves,
              max_depth=depth, min_child_samples=40, reg_lambda=1, random_state=20261013,
              n_jobs=4, deterministic=True, force_col_wise=True, verbosity=-1)
    if val is not None:
        return model.fit(frame[NAMES],frame.speed_kmh,eval_X=val[NAMES],eval_y=val.speed_kmh,
                         eval_metric='l1',callbacks=[lgb.early_stopping(35,verbose=False)])
    return model.fit(frame[NAMES],frame.speed_kmh)

control = fit(roads[roads.split == 'train'])
val = roads[(roads.split == 'validation') & ~roads.road_id.isin(excluded)]
assert not set(val.road_id) & (excluded | set(train.road_id))
candidates = [fit(train,l,d,val) for l,d in [(15,5),(31,6)]]
scores = [np.abs(np.clip(m.predict(val[NAMES]),15,50)-val.speed_kmh).mean() for m in candidates]
isolated = candidates[np.argmin(scores)]
print('validation rows, MAEs, selected leaves, trees',len(val),scores,isolated.num_leaves,isolated.best_iteration_)
flat = np.vstack([p['parts'] for p in parts])
x = pd.DataFrame(flat[:,2:],columns=NAMES)
def speeds(model):
    return np.round(np.clip(model.predict(x),15,50),1)
assert np.allclose(speeds(control), flat[:,1])
starts = np.cumsum([0]+[len(p['parts']) for p in parts[:-1]])
def totals(v):
    return np.add.reduceat(flat[:,0]*3.6/v,starts)
for i,p in enumerate(parts):
    r = data.iloc[i]
    assert (r.route_id,r.departure_at,r.baseline_s) == (p['id'],p['at'],p['osrm'])
    assert abs(expected_seconds(r)-r.simulated_travel_s)<1e-6
data['current'] = totals(flat[:,1])
assert np.allclose(data.current,[p['seconds'] for p in parts])
data['isolated'] = totals(speeds(isolated))
data['segment_world'] = totals(expected(x))
data['below_floor'] = data.simulated_travel_s > 240*data.distance_km
data['unavoidable_s'] = (data.simulated_travel_s-240*data.distance_km).clip(lower=0)
assert (data.current <= 240*data.distance_km+1e-5).all()
data['slot'] = data.departure_at.str.slice(5,16)
data['aligned'] = [p['aligned'] for p in parts]
print('aligned',data.aligned.sum(),'train rows',len(train))
def summary(g,ref='simulated_travel_s'):
    err = g[['baseline_s','current','isolated']].sub(g[ref],axis=0)
    delta = err.isolated.abs()-err.baseline_s.abs()
    routes = delta.groupby(g.route_id).mean().to_numpy()
    rng = np.random.default_rng(20261217)
    ci = np.quantile(rng.choice(routes,(10000,len(routes))).mean(axis=1),[.025,.975])
    return dict(n=len(routes),below_floor=g.below_floor.sum(),floor_mae=g.unavoidable_s.mean(),km=g.distance_km.mean(),min_km=g.distance_km.min(),max_km=g.distance_km.max(),
                **err.abs().mean().to_dict(),bias=err.isolated.mean(),wins=int((routes<0).sum()),
                lo=ci[0],hi=ci[1],reduction=100*(1-err.isolated.abs().mean()/err.baseline_s.abs().mean()))
report={'all':summary(data),'original11':summary(data[data.overlap==0]),
        'other29':summary(data[data.overlap>0])}
for col in ['slot',pd.cut(data.distance_km,[0,1,3,5,10,100])]:
    for key,g in data.groupby(col,observed=True):
        report[str(key)] = summary(g)
print('MAE against own synthetic generator only (seconds)',
      (data.isolated-data.segment_world).abs().mean())
table=pd.DataFrame(report).T
print(table[['n','below_floor','floor_mae','baseline_s','isolated','reduction']].round(3).to_string())
table.to_csv(OUT/'audit_summary_seconds.csv')
data.to_csv(OUT/'audit_cases_seconds.csv',index=False)
