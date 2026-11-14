/// 运营后台单页（内联 HTML/CSS/JS，无外部依赖）。
/// 通过 /admin/api 拉取数据，token 存 localStorage。
const String adminPageHtml = r'''
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>吃什么 · 运营后台</title>
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { font-family: -apple-system, "PingFang SC", "Microsoft YaHei", sans-serif;
         background: #f4f6f9; color: #1c2530; }
  .hidden { display: none !important; }
  /* 登录 */
  .login-wrap { min-height: 100vh; display: flex; align-items: center; justify-content: center; }
  .login-card { background: #fff; padding: 40px; border-radius: 16px; width: 360px;
                box-shadow: 0 8px 30px rgba(20,40,70,.08); }
  .login-card h1 { font-size: 22px; margin-bottom: 6px; }
  .login-card p { color: #6b7785; font-size: 13px; margin-bottom: 24px; }
  .field { margin-bottom: 16px; }
  .field label { display: block; font-size: 13px; color: #54606e; margin-bottom: 6px; }
  .field input { width: 100%; padding: 11px 12px; border: 1px solid #d8dee6; border-radius: 8px;
                 font-size: 14px; outline: none; }
  .field input:focus { border-color: #2e7d32; }
  .btn { width: 100%; padding: 12px; border: 0; border-radius: 8px; background: #2e7d32;
         color: #fff; font-size: 15px; font-weight: 600; cursor: pointer; }
  .btn:hover { background: #256629; }
  .err { color: #c62828; font-size: 13px; margin-top: 12px; min-height: 18px; }
  /* 主界面 */
  header.top { background: #fff; border-bottom: 1px solid #e6ebf0; padding: 16px 28px;
               display: flex; align-items: center; justify-content: space-between; }
  header.top .brand { font-size: 18px; font-weight: 700; }
  header.top .brand span { color: #2e7d32; }
  .logout { background: none; border: 1px solid #d8dee6; border-radius: 6px; padding: 6px 14px;
            font-size: 13px; color: #54606e; cursor: pointer; }
  .container { max-width: 1200px; margin: 0 auto; padding: 24px 28px 60px; }
  .cards { display: grid; grid-template-columns: repeat(auto-fit, minmax(160px, 1fr)); gap: 16px; }
  .card { background: #fff; border-radius: 12px; padding: 18px 20px;
          box-shadow: 0 2px 10px rgba(20,40,70,.05); }
  .card .num { font-size: 28px; font-weight: 700; margin-top: 6px; }
  .card .label { font-size: 13px; color: #6b7785; }
  .card .num.green { color: #2e7d32; }
  .card .num.gold { color: #b8860b; }
  .tabs { display: flex; gap: 8px; margin: 28px 0 16px; }
  .tab { padding: 8px 18px; border-radius: 20px; border: 1px solid #d8dee6; background: #fff;
         font-size: 14px; cursor: pointer; color: #54606e; }
  .tab.active { background: #2e7d32; color: #fff; border-color: #2e7d32; }
  .panel { background: #fff; border-radius: 12px; padding: 8px 20px 20px;
           box-shadow: 0 2px 10px rgba(20,40,70,.05); overflow-x: auto; }
  table { width: 100%; border-collapse: collapse; font-size: 13px; }
  th, td { text-align: left; padding: 12px 10px; border-bottom: 1px solid #eef1f5; white-space: nowrap; }
  th { color: #6b7785; font-weight: 600; font-size: 12px; }
  tr:hover td { background: #fafbfc; }
  .badge { display: inline-block; padding: 3px 10px; border-radius: 12px; font-size: 12px; }
  .badge.on { background: #e6f4e8; color: #2e7d32; }
  .badge.off { background: #eceff2; color: #8a94a0; }
  .badge.paid { background: #e6f4e8; color: #2e7d32; }
  .badge.pending { background: #fdf3e0; color: #b8860b; }
  .muted { color: #8a94a0; }
  .section-title { font-size: 15px; font-weight: 600; padding: 16px 0 4px; }
</style>
</head>
<body>

<div id="login-view" class="login-wrap">
  <div class="login-card">
    <h1>吃什么 · 运营后台</h1>
    <p>管理员登录</p>
    <div class="field"><label>用户名</label><input id="login-username" autocomplete="username"></div>
    <div class="field"><label>密码</label><input id="login-password" type="password" autocomplete="current-password"></div>
    <button class="btn" id="login-btn">登 录</button>
    <div class="err" id="login-err"></div>
  </div>
</div>

<div id="main-view" class="hidden">
  <header class="top">
    <div class="brand">吃什么 <span>· 运营后台</span></div>
    <button class="logout" id="logout-btn">退出登录</button>
  </header>
  <div class="container">
    <div class="cards" id="stats-cards"></div>
    <div class="tabs">
      <button class="tab active" data-tab="users">用户管理</button>
      <button class="tab" data-tab="orders">订单管理</button>
    </div>
    <div class="panel" id="panel-users">
      <div class="section-title">用户列表 <span class="muted" id="users-count"></span></div>
      <table><thead><tr>
        <th>用户名</th><th>邮箱</th><th>昵称</th><th>会员</th><th>到期</th><th>最近登录</th><th>注册时间</th>
      </tr></thead><tbody id="users-tbody"></tbody></table>
    </div>
    <div class="panel hidden" id="panel-orders">
      <div class="section-title">订单列表 <span class="muted" id="orders-count"></span></div>
      <table><thead><tr>
        <th>订单号</th><th>用户 ID</th><th>套餐</th><th>金额</th><th>状态</th>
      </tr></thead><tbody id="orders-tbody"></tbody></table>
    </div>
  </div>
</div>

<script>
const API = '/admin/api';
const $ = (id) => document.getElementById(id);
const esc = (s) => String(s ?? '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const token = () => localStorage.getItem('admin_token') || '';

function fmtDate(s) {
  if (!s) return '<span class="muted">—</span>';
  const d = new Date(s);
  if (isNaN(d)) return esc(s);
  const p = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${p(d.getMonth()+1)}-${p(d.getDate())} ${p(d.getHours())}:${p(d.getMinutes())}`;
}

async function api(path, options = {}) {
  const resp = await fetch(API + path, {
    ...options,
    headers: { 'Content-Type': 'application/json', 'Authorization': 'Bearer ' + token(), ...(options.headers || {}) },
  });
  if (resp.status === 401) { logout(); throw new Error('登录已过期'); }
  const data = await resp.json().catch(() => ({}));
  if (!resp.ok) throw new Error(data.error?.message || ('请求失败 ' + resp.status));
  return data;
}

async function login() {
  $('login-err').textContent = '';
  const username = $('login-username').value.trim();
  const password = $('login-password').value;
  if (!username || !password) { $('login-err').textContent = '请输入用户名和密码'; return; }
  $('login-btn').disabled = true;
  try {
    const resp = await fetch(API + '/login', {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ username, password }),
    });
    const data = await resp.json().catch(() => ({}));
    if (!resp.ok) throw new Error(data.error?.message || '登录失败');
    localStorage.setItem('admin_token', data.token);
    showMain();
  } catch (e) {
    $('login-err').textContent = e.message || '登录失败';
  } finally {
    $('login-btn').disabled = false;
  }
}

function logout() {
  localStorage.removeItem('admin_token');
  $('main-view').classList.add('hidden');
  $('login-view').classList.remove('hidden');
}

async function showMain() {
  $('login-view').classList.add('hidden');
  $('main-view').classList.remove('hidden');
  await Promise.all([loadStats(), loadUsers(), loadOrders()]);
}

async function loadStats() {
  const s = await api('/stats');
  const cards = [
    { label: '总用户数', num: s.totalUsers },
    { label: '活跃会员', num: s.activeMembers, cls: 'green' },
    { label: '订单总数', num: s.totalOrders },
    { label: '已支付订单', num: s.paidOrders, cls: 'green' },
    { label: '总营收 (¥)', num: s.totalRevenue?.toFixed(2), cls: 'gold' },
    { label: '今日新用户', num: s.newUsersToday },
    { label: '本周新用户', num: s.newUsersThisWeek },
  ];
  $('stats-cards').innerHTML = cards.map(c =>
    `<div class="card"><div class="label">${c.label}</div><div class="num ${c.cls || ''}">${c.num ?? 0}</div></div>`
  ).join('');
}

function memberBadge(u) {
  if (u.membershipActive) return '<span class="badge on">会员中</span>';
  if (u.isMember) return '<span class="badge off">已过期</span>';
  return '<span class="badge off">非会员</span>';
}

async function loadUsers() {
  const { users } = await api('/users');
  $('users-count').textContent = `（共 ${users.length} 人）`;
  $('users-tbody').innerHTML = users.map(u => `<tr>
    <td>${esc(u.username)}</td><td>${esc(u.email)}</td><td>${esc(u.nickname)}</td>
    <td>${memberBadge(u)}${u.membershipActive && u.membershipDaysLeft != null ? `<span class="muted"> 剩${u.membershipDaysLeft}天</span>` : ''}</td>
    <td>${fmtDate(u.memberExpiresAt)}</td><td>${fmtDate(u.lastLoginAt)}</td><td>${fmtDate(u.createdAt)}</td>
  </tr>`).join('');
}

async function loadOrders() {
  const { orders } = await api('/orders');
  $('orders-count').textContent = `（共 ${orders.length} 单）`;
  $('orders-tbody').innerHTML = orders.map(o => `<tr>
    <td>${esc(o.orderId)}</td><td>${esc(o.userId)}</td><td>${esc(o.planId)}</td>
    <td>¥${esc(o.totalAmount)}</td>
    <td><span class="badge ${o.status === 'paid' ? 'paid' : 'pending'}">${o.status === 'paid' ? '已支付' : '待支付'}</span></td>
  </tr>`).join('');
}

document.querySelectorAll('.tab').forEach(t => t.addEventListener('click', () => {
  document.querySelectorAll('.tab').forEach(x => x.classList.remove('active'));
  t.classList.add('active');
  $('panel-users').classList.toggle('hidden', t.dataset.tab !== 'users');
  $('panel-orders').classList.toggle('hidden', t.dataset.tab !== 'orders');
}));
$('login-btn').addEventListener('click', login);
$('login-password').addEventListener('keydown', e => { if (e.key === 'Enter') login(); });
$('logout-btn').addEventListener('click', logout);

if (token()) { showMain().catch(logout); }
</script>
</body>
</html>
''';
