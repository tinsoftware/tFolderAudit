// Trang Bài viết (không nạp app.js): nút sáng / tối – giống phần đầu app.js.
import { ic } from './icons.js';

const th = document.getElementById('th');
const setTh = () => { th.innerHTML = ic(document.documentElement.dataset.theme === 'dark' ? 'moon' : 'sun'); };
if (th) {
  setTh();
  th.onclick = () => { const d = document.documentElement, n = d.dataset.theme === 'dark' ? 'light' : 'dark'; d.dataset.theme = n; try { localStorage.setItem('tfa-theme', n); } catch { /* */ } setTh(); };
}
