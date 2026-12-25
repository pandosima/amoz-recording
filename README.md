# Amoz Robot Framework Demo Suite

Bộ test/demo tự động dùng **Robot Framework + `robotframework-browser` (Playwright)** để chạy 3 kịch bản nghiệp vụ Amoz và **quay video `.webm`** gửi khách hàng.

## Cấu trúc thư mục

```text
robot-demo/
├── config/
│   ├── env.local.example.yaml  # Mẫu cấu hình local (dùng chung cổng 3003)
│   ├── env.prod.example.yaml   # Mẫu cấu hình production (2 URL riêng biệt)
│   ├── env.local.yaml          # Bản local của bạn (git-ignored)
│   └── env.prod.yaml           # Bản production của bạn (git-ignored)
├── resources/
│   ├── common.resource         # Mở browser có quay video, banner bước demo
│   ├── business.resource       # Keywords cho Dining, Orders, Inventory/SCM, Finance, Facebook
│   └── website.resource        # Keywords cho Website nhà hàng & Website thời trang
├── tests/
│   ├── 01_restaurant_demo.robot
│   ├── 02_fashion_website_demo.robot
│   └── 03_facebook_order_demo.robot
├── videos/                     # Video .webm quay được sau mỗi lần chạy (git-ignored)
├── results/                    # log.html, report.html, output.xml (git-ignored)
├── requirements.txt
└── run_demo.ps1
```

## 1. Thiết lập môi trường (làm 1 lần)

Trong PowerShell tại thư mục `e:\amoz\robot-demo`:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\rfbrowser.exe init chromium
```

## 2. Cấu hình tách biệt Local và Production

```powershell
Copy-Item config\env.local.example.yaml config\env.local.yaml
Copy-Item config\env.prod.example.yaml config\env.prod.yaml
```

- **`config/env.local.yaml`**: cả `restaurant_website` và `fashion_website` đều dùng `http://localhost:3003`.
- **`config/env.prod.yaml`**: điền 2 URL riêng biệt cho `restaurant_website` và `fashion_website`.

> Không commit `config/env.local.yaml` hoặc `config/env.prod.yaml` lên git.

## 3. Chạy ở Local (lần lượt trên cổng 3003)

```powershell
# Bước 1: Bật website thời trang trên localhost:3003 rồi chạy
.\run_demo.ps1 -Env local -Suite tests\02_fashion_website_demo.robot

# Bước 2: Chuyển sang website nhà hàng trên localhost:3003 rồi chạy
.\run_demo.ps1 -Env local -Suite tests\01_restaurant_demo.robot

# Kịch bản 3: Facebook order
.\run_demo.ps1 -Env local -Suite tests\03_facebook_order_demo.robot
```

*(Tùy chọn: ghi đè nhanh URL website bằng `-WebsiteUrl "http://localhost:3003"`.)*

## 4. Chạy trên Production (song song)

```powershell
# Chạy song song toàn bộ các suite trong tests/
.\run_demo.ps1 -Env prod -Parallel

# Hoặc chạy song song chỉ nhà hàng và thời trang
.\run_demo.ps1 -Env prod -Parallel -Suite "tests\01_restaurant_demo.robot,tests\02_fashion_website_demo.robot"
```

Khi chạy `-Parallel`, mỗi suite lưu riêng trong:
- Video: `robot-demo\videos\<timestamp>\<ten_suite>\*.webm`
- Báo cáo: `robot-demo\results\<timestamp>\<ten_suite>\report.html`

## 5. Đăng nhập sẵn Facebook cho Kịch bản 3 (Persistent Context)

Chạy 1 lần để mở Chromium, tự đăng nhập tài khoản Facebook cá nhân (đóng vai khách), sau đó đóng cửa sổ trình duyệt để lưu phiên vào `.fb-profile/` (đã git-ignore):

```powershell
.\save_fb_profile.ps1
```

Khi chạy `tests\03_facebook_order_demo.robot`, Robot tự dùng lại phiên Facebook trong `.fb-profile/` để mở `urls.facebook_post_url` và bình luận mà không cần đăng nhập lại.
