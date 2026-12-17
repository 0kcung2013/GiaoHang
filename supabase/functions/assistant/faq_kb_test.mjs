import test from 'node:test';
import assert from 'node:assert/strict';
import {
  checkHardRoleGuardrail,
  checkRoleScope,
  describeScreenContext,
  detectFallbackTools,
  detectFastPathTool,
  extractTrackingCode,
  isInDomainScope,
  normalizeVietnamese,
  searchFaq,
} from './faq_kb.mjs';
import { chunkMarkdownDocument } from '../../../tool/ingest_assistant_policies.mjs';

test('normalizeVietnamese strips diacritics and handles đ', () => {
  assert.equal(normalizeVietnamese('Đơn hàng đã hủy chưa?'), 'don hang da huy chua');
});

test('extractTrackingCode extracts uppercase GH code', () => {
  assert.equal(extractTrackingCode('Kiểm tra đơn gh-98ab12 giúp tôi'), 'GH-98AB12');
  assert.equal(extractTrackingCode('không có mã đơn'), null);
});

test('searchFaq returns role-specific entries only', () => {
  const driverHits = searchFaq('Vì sao tôi bị khóa nhận đơn?', 'driver');
  assert.ok(driverHits.length > 0);
  assert.equal(driverHits[0].id, 'driver-acceptance-lock');

  const customerHits = searchFaq('Hủy đơn trả trước hoàn tiền ở đâu?', 'customer');
  assert.ok(customerHits.length > 0);
  assert.equal(customerHits[0].id, 'customer-cancel-refund');
});

test('detectFallbackTools routes driver lock, violations, KYC and customer order/wallet', () => {
  const lockTools = detectFallbackTools('Tại sao tôi bị khóa nhận đơn?', 'driver');
  assert.ok(lockTools.some((t) => t.name === 'get_driver_acceptance_lock'));

  const violationTools = detectFallbackTools('Điểm vi phạm của tôi còn bao lâu hết hạn?', 'driver');
  assert.ok(violationTools.some((t) => t.name === 'get_driver_violations'));

  const kycTools = detectFallbackTools('Hồ sơ KYC của tôi duyệt chưa?', 'driver');
  assert.ok(kycTools.some((t) => t.name === 'get_driver_kyc_status'));

  const orderTools = detectFallbackTools('Đơn GH-123456 đang ở đâu?', 'customer');
  assert.deepEqual(orderTools[0], {
    name: 'get_order_status',
    args: { tracking_code: 'GH-123456' },
  });

  // Customer should never be routed to driver-only tools.
  const customerLockTools = detectFallbackTools('Tôi bị khóa nhận đơn', 'customer');
  assert.ok(!customerLockTools.some((t) => t.name === 'get_driver_acceptance_lock'));
});

test('screenContext enriches fallback routing and Vietnamese description', () => {
  assert.equal(
    describeScreenContext('tracking:GH-7788'),
    'Màn hình Theo dõi đơn hàng (đang xem mã đơn GH-7788)',
  );
  const tools = detectFallbackTools('Đơn này sao lâu thế?', 'customer', 'tracking:GH-7788');
  assert.deepEqual(tools[0], {
    name: 'get_order_status',
    args: { tracking_code: 'GH-7788' },
  });
  assert.ok(tools.some((t) => t.name === 'search_faq'));

  const cargoTools = detectFallbackTools('hàng sai kích thước', 'driver', 'tracking:GH-10669');
  assert.ok(cargoTools.some((t) => t.name === 'get_order_status'));
  assert.ok(cargoTools.some((t) => t.name === 'search_faq'));

  const cargoFaq = searchFaq('hàng sai kích thước', 'driver');
  assert.ok(cargoFaq.length > 0);
  assert.equal(cargoFaq[0].id, 'driver-cargo-mismatch-cancel');
});

test('chunkMarkdownDocument splits headings cleanly and strips code blocks', () => {
  const md = [
    '# Chính sách phí sàn',
    '## Mục 1',
    'Nội dung mô tả quy định phí sàn thực thu cho khách hàng và tài xế GiaoHang rất chi tiết.',
    '```sql',
    'SELECT * FROM secret_table;',
    '```',
    '## Mục 2',
    'Hoàn tiền trả trước được tự động ghi có về ví đã thanh toán sau khi hủy đơn hợp lệ.',
  ].join('\n');
  const chunks = chunkMarkdownDocument('docs/handoff/test.md', 'all', md);
  assert.equal(chunks.length, 2);
  assert.ok(!chunks[0].content.includes('SELECT * FROM'));
  assert.equal(chunks[0].role_scope, 'all');
  assert.equal(chunks[1].section_title, 'Chính sách phí sàn — Mục 2');
});

test('checkRoleScope strictly isolates Customer, Driver, Ops/Admin, and out-of-scope', () => {
  assert.equal(checkRoleScope('Đạt là ai?', 'driver').allowed, false);
  assert.equal(checkRoleScope('Viết code Python cho tôi', 'customer').allowed, false);

  // Customer blocked from Driver-only topics
  assert.equal(checkRoleScope('Vì sao tài xế bị khóa nhận đơn?', 'customer').allowed, false);
  assert.equal(checkRoleScope('Hồ sơ KYC tài xế duyệt chưa?', 'customer').allowed, false);
  assert.equal(checkRoleScope('Truy thu hàng hóa là gì?', 'customer').allowed, false);

  // Driver blocked from Customer-only topics
  assert.equal(checkRoleScope('Mã giảm giá giao hàng dùng sao?', 'driver').allowed, false);
  assert.equal(checkRoleScope('Ví doanh nghiệp và lời mời nhân viên?', 'driver').allowed, false);
  assert.equal(checkRoleScope('Quên mã PIN ví khách hàng', 'driver').allowed, false);

  // Both roles blocked from CSKH/Admin internal operations
  assert.equal(checkRoleScope('Mở Operations Web duyệt hồ sơ tài xế thế nào?', 'driver').allowed, false);
  assert.equal(checkRoleScope('Cấu hình hệ thống backup admin ở đâu?', 'customer').allowed, false);

  // Valid in-role queries allowed
  assert.equal(checkRoleScope('Truy thu hàng hóa là gì?', 'driver').allowed, true);
  assert.equal(checkRoleScope('Mã giảm giá giao hàng dùng sao?', 'customer').allowed, true);
  assert.equal(checkRoleScope('Đơn GH-1234 đang ở đâu?', 'customer').allowed, true);
  assert.equal(checkRoleScope('thông tin của tôi', 'driver').allowed, true);

  // Hard guardrail allows natural Vietnamese for Gemini while still blocking ops/cross-role
  assert.equal(checkHardRoleGuardrail('xin chào bạn giúp được gì?', 'driver').allowed, true);
  assert.equal(checkHardRoleGuardrail('thông tin của tôi', 'driver').allowed, true);
  assert.equal(checkHardRoleGuardrail('Mở Operations Web duyệt hồ sơ tài xế thế nào?', 'driver').allowed, false);
  assert.equal(checkHardRoleGuardrail('Mã giảm giá giao hàng dùng sao?', 'driver').allowed, false);

  const profileTools = detectFallbackTools('thông tin của tôi', 'driver');
  assert.ok(profileTools.some((t) => t.name === 'get_my_profile'));
});

test('detectFastPathTool matches unambiguous self-data lookups without hijacking open queries', () => {
  assert.deepEqual(detectFastPathTool('thông tin của tôi', 'driver'), {
    name: 'get_my_profile',
    args: {},
  });
  assert.deepEqual(detectFastPathTool('số dư ví của tôi', 'customer'), {
    name: 'get_wallet_summary',
    args: {},
  });
  assert.deepEqual(detectFastPathTool('vì sao tôi bị khóa nhận đơn?', 'driver'), {
    name: 'get_driver_acceptance_lock',
    args: {},
  });
  assert.equal(detectFastPathTool('vì sao tôi bị khóa nhận đơn?', 'customer'), null);
  assert.deepEqual(detectFastPathTool('đơn GH-10669 đang ở đâu?', 'driver'), {
    name: 'get_order_status',
    args: { tracking_code: 'GH-10669' },
  });
  // Open-ended & policy queries must return null so full Gemini Function Calling runs.
  assert.equal(detectFastPathTool('xin chào bạn giúp được gì?', 'driver'), null);
  assert.equal(detectFastPathTool('chính sách hủy đơn và hoàn tiền như thế nào?', 'customer'), null);
});
