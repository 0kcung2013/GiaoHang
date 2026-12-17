import test from 'node:test';
import assert from 'node:assert/strict';
import {
  ISSUE_TYPES,
  classifyIssue,
  getPlaybook,
  isGeneralAccountQuestion,
  issueLabel,
  issueOptions,
  issueOptionsForStatus,
  orderPhase,
  renderPlaybookAnswer,
} from './playbooks.mjs';

test('classifyIssue nhận diện các câu mô tả phổ biến', () => {
  const cases = [
    ['hàng sai kích thước', 'driver', 'cargo_mismatch'],
    ['kiện hàng quá khổ không vừa xe', 'driver', 'cargo_mismatch'],
    ['hàng quá cân cồng kềnh', 'customer', 'cargo_mismatch'],
    ['Người nhận từ chối nhận hàng', 'driver', 'receiver_refused'],
    ['khách không muốn lấy hàng nữa', 'driver', 'receiver_refused'],
    ['người nhận không nghe máy', 'driver', 'receiver_unreachable'],
    ['shop đóng cửa', 'driver', 'pickup_issue'],
    ['cửa hàng đóng cửa', 'driver', 'pickup_issue'],
    ['quán nghỉ bán rồi', 'driver', 'pickup_issue'],
    ['Sai địa chỉ giao', 'customer', 'address_issue'],
    ['hàng bị vỡ', 'customer', 'goods_damaged_lost'],
    ['tài xế chưa đến', 'customer', 'driver_delay'],
    ['tài xế không liên lạc được', 'customer', 'driver_delay'],
    ['tôi bị kẹt xe', 'driver', 'driver_delay'],
    ['thu sai tiền COD', 'customer', 'payment_cod'],
  ];
  for (const [text, role, expected] of cases) {
    assert.equal(classifyIssue(text, role), expected, text);
  }
});

test('classifyIssue trả null khi không rõ để hỏi lại', () => {
  assert.equal(classifyIssue('giúp tôi với', 'customer'), null);
  assert.equal(classifyIssue('', 'driver'), null);
});

test('mọi loại sự cố đều có playbook cho cả hai vai trò', () => {
  for (const role of ['customer', 'driver']) {
    for (const type of ISSUE_TYPES) {
      for (const status of ['assigned', 'delivering', 'returning', 'risk_hold']) {
        const book = getPlaybook(role, type, status);
        assert.ok(book, `${role}/${type}/${status}`);
        assert.ok(book.steps.length >= 3);
        assert.ok(['normal', 'high'].includes(book.priority));
      }
    }
  }
  assert.equal(issueOptions('driver').length, 8);
});

test('tài xế: người nhận từ chối khi đang giao => giữ hàng, chuyển CSKH ưu tiên cao', () => {
  const out = renderPlaybookAnswer({
    role: 'driver',
    issueType: 'receiver_refused',
    status: 'delivering',
    trackingCode: 'GH-1001',
    statusLabel: 'Đang giao hàng',
  });
  assert.ok(out.book.escalate);
  assert.equal(out.book.priority, 'high');
  assert.match(out.text, /GH-1001/);
  assert.match(out.text, /giữ hàng/);
  assert.match(out.text, /Chuyển CSKH/);
});

test('khách: người nhận từ chối khi chưa lấy hàng => có thể hủy đơn, không bắt buộc CSKH', () => {
  const book = getPlaybook('customer', 'receiver_refused', 'confirmed');
  assert.equal(book.escalate, false);
  assert.match(book.steps.join(' '), /Hủy đơn/);
});

test('nhãn sự cố theo vai trò và giai đoạn đơn', () => {
  assert.equal(issueLabel('customer', 'driver_delay'), 'Tài xế chậm hoặc không đến');
  assert.equal(issueLabel('driver', 'driver_delay'), 'Tôi bị chậm / gặp sự cố trên đường');
  assert.equal(orderPhase('picking_up'), 'pre_pickup');
  assert.equal(orderPhase('returning'), 'returning');
});

test('issueOptionsForStatus lọc gợi ý theo trạng thái đơn (picking_up vs delivering)', () => {
  const prePickupIds = issueOptionsForStatus('driver', 'picking_up').map((o) => o.id);
  assert.ok(!prePickupIds.includes('receiver_refused'));
  assert.ok(!prePickupIds.includes('receiver_unreachable'));
  assert.equal(prePickupIds[0], 'pickup_issue');
  assert.ok(prePickupIds.includes('cargo_mismatch'));
  assert.ok(prePickupIds.includes('driver_delay'));

  const deliveringIds = issueOptionsForStatus('driver', 'delivering').map((o) => o.id);
  assert.equal(deliveringIds.length, 6);
  assert.equal(deliveringIds[0], 'receiver_refused');
});

test('isGeneralAccountQuestion tách câu hỏi tài khoản khỏi sự cố đơn hàng', () => {
  assert.equal(isGeneralAccountQuestion('Vì sao tôi bị khóa nhận đơn?', 'driver'), true);
  assert.equal(isGeneralAccountQuestion('Điểm vi phạm của tôi còn bao lâu hết hạn?', 'driver'), true);
  assert.equal(isGeneralAccountQuestion('Kiểm tra số dư ví của tôi', 'customer'), true);
  assert.equal(isGeneralAccountQuestion('Hồ sơ KYC của tôi đang ở trạng thái nào?', 'driver'), true);
  assert.equal(isGeneralAccountQuestion('Người nhận từ chối nhận hàng', 'driver'), false);
  assert.equal(isGeneralAccountQuestion('Sai địa chỉ giao', 'customer'), false);
});
