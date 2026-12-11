// Sáng / tối theo lựa chọn đã lưu, không có thì theo máy (chạy trước khi vẽ trang để không nháy màu)
try { const m = localStorage.getItem('tfa-theme') || (matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light'); document.documentElement.dataset.theme = m; } catch (e) { /* chặn lưu trữ */ }
