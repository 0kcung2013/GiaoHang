"use strict";

const workPhases = {
  late: { label: "Quá hạn", color: "#ff9f8f" },
  waiting: { label: "Chưa phản hồi", color: "#ffd08f" },
  responded: { label: "Đã phản hồi", color: "#83e3c4" },
};

function joinWorkCases(tickets, snapshot) {
  const cases = new Map((snapshot?.cases ?? []).map((item) => [item.id, item]));
  const orders = new Map((snapshot?.orders ?? []).map((item) => [item.id, item]));
  return tickets.map((ticket) => {
    const fromCase = cases.get(ticket.id);
    const location = fromCase && hasPoint(fromCase) ? fromCase : orders.get(ticket.orderId);
    const point = { lat: location?.lat, lng: location?.lng };
    return {
      ...ticket, ...point,
      zone: zone(point),
      created: Date.parse(ticket.createdAt),
      responded: Date.parse(ticket.respondedAt),
      escalated: Date.parse(ticket.escalatedAt),
      due: Date.parse(ticket.dueAt),
    };
  });
}

function phaseAt(ticket, at) {
  if (ticket.responded <= at) return "responded";
  if (ticket.due <= at) return "late";
  return "waiting";
}

function casesAt(tickets, at, region) {
  return tickets.filter((ticket) => ticket.created <= at &&
    (region < 0 || ticket.zone === region)).map((ticket) => ({
      ...ticket,
      phase: phaseAt(ticket, at),
    })).sort((left, right) => {
      const phaseOrder = { late: 0, waiting: 1, responded: 2 };
      return phaseOrder[left.phase] - phaseOrder[right.phase] ||
        right.priority - left.priority ||
        (left.due || Infinity) - (right.due || Infinity) ||
        left.created - right.created;
    });
}

function matchesPhase(ticket, filter) {
  if (filter === "all") return true;
  if (filter === "waiting") return ticket.phase !== "responded";
  return ticket.phase === filter;
}

function workMilestones(ticket) {
  return [
    { label: "Tạo yêu cầu", at: ticket.created },
    { label: "Phản hồi đầu tiên", at: ticket.responded },
    { label: "Chuyển Admin", at: ticket.escalated },
  ].filter(({ at }) => Number.isFinite(at)).sort((left, right) => left.at - right.at);
}
