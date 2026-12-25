# Amoz Robot Framework Demo Suite

Bộ test/demo tự động dùng **Robot Framework + `robotframework-browser` (Playwright)** để chạy 3 kịch bản nghiệp vụ Amoz và **quay video `.webm`** gửi khách hàng.

## Yêu cầu hệ thống

- **OS:** Windows (PowerShell 5.1+), Linux, hoặc macOS
- **Python:** 3.10+ (đã thêm vào `PATH`)
- **Node.js:** 18+ (bắt buộc để `rfbrowser init` cài Playwright/Chromium)
- **Kết nối mạng:** cần khi cài dependencies và khi chạy demo với Production hoặc Facebook

## Cấu trúc thư mục

```text
robot-demo/
├── config/
│   ├── env.example.yaml        # Mẫu cấu hình chung (tùy chọn)
│   ├── env.local.example.yaml  # Mẫu cấu hình local (dùng chung cổng 3003)
│   ├── env.prod.example.yaml   # Mẫu cấu hình production (2 URL riêng biệt)
│   ├── env.local.yaml          # Bản local của bạn (git-ignored)
│   └── env.prod.yaml           # Bản production của bạn (git-ignored)
├── resources/
│   ├── common.resource         # Mở browser có quay video, banner bước demo
│   ├── business.resource       # Keywords cho Dining, Orders, Inventory/SCM, Finance, Facebook
│   └── website.resource        # Keywords cho Website nhà hàng & Website thời trang
├── tests/
│   ├── 01_restaurant_demo.robot      # Kịch bản 1: Nhà hàng (đặt bàn, gọi món, bếp/POS, thanh toán)
│   ├── 02_fashion_website_demo.robot # Kịch bản 2: Website thời trang (đặt hàng, vận chuyển GHN/GHTK)
│   └── 03_facebook_order_demo.robot  # Kịch bản 3: Facebook order (bình luận chốt đơn, tạo đơn, giao hàng)
├── .fb-profile/                # Phiên đăng nhập Facebook lưu sẵn (git-ignored)
├── videos/                     # Video .webm quay được sau mỗi lần chạy (git-ignored)
├── results/                    # log.html, report.html, output.xml (git-ignored)
├── requirements.txt
├── run_demo.ps1                # Script chạy demo (local/prod, tuần tự/song song)
└── save_fb_profile.ps1         # Script đăng nhập Facebook 1 lần cho Kịch bản 3
```

---

## 1. Thiết lập môi trường (làm 1 lần)

Mở terminal tại thư mục `robot-demo`:

### Windows (PowerShell)

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install --upgrade pip
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\rfbrowser.exe init chromium
```

### Linux / macOS (bash / zsh)

```bash
python3 -m venv .venv
.venv/bin/python -m pip install --upgrade pip
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/rfbrowser init chromium
```

> Trên **Linux**, nếu Chromium báo thiếu thư viện hệ thống, chạy thêm:
> ```bash
> .venv/bin/rfbrowser install-deps chromium
> ```
> (Trên máy không có GUI / server Linux, chạy kèm `--variable HEADLESS_OVERRIDE:True` hoặc đặt `browser.headless: true` trong YAML.)

> Nếu gặp lỗi thiếu Chromium, chạy lại lệnh `rfbrowser init chromium`.

---

## 2. Thiết lập file cấu hình & biến môi trường

Sao chép file mẫu tương ứng:

**Windows (PowerShell):**
```powershell
Copy-Item config\env.local.example.yaml config\env.local.yaml
Copy-Item config\env.prod.example.yaml config\env.prod.yaml
```

**Linux / macOS (bash / zsh):**
```bash
cp config/env.local.example.yaml config/env.local.yaml
cp config/env.prod.example.yaml config/env.prod.yaml
```

> **Lưu ý bảo mật:** Không commit `config/env.yaml`, `config/env.local.yaml`, `config/env.prod.yaml`, `.env`, hoặc `.fb-profile/` lên git (các file/thư mục này đã có trong `.gitignore`).

### Giải thích các nhóm biến trong YAML

#### 2.1 Chung & Trình duyệt (`environment`, `browser`)

| Biến | Mặc định | Mô tả |
|---|---|---|
| `environment` | `"local"` / `"production"` | Tên môi trường chạy demo |
| `browser.type` | `"chromium"` | Loại trình duyệt: `chromium` \| `firefox` \| `webkit` |
| `browser.headless` | `false` | `false` để mở cửa sổ trình duyệt xem trực tiếp; `true` để chạy ẩn |
| `browser.slow_mo` | `"500ms"` | Làm chậm từng thao tác để video demo dễ theo dõi |
| `browser.viewport_width` | `1280` | Chiều rộng khung hình video |
| `browser.viewport_height` | `720` | Chiều cao khung hình video |
| `browser.record_video` | `true` | Bật/tắt quay video `.webm` |
| `browser.timeout` | `"20s"` (local) / `"30s"` (prod) | Timeout chờ phần tử xuất hiện |
| `browser.pause_between_steps` | `"1s"` | Thời gian dừng giữa các bước demo |
| `browser.fb_profile_dir` | `".fb-profile"` | Thư mục lưu phiên Facebook cho Kịch bản 3 |

#### 2.2 Đường dẫn hệ thống (`urls`)

| Biến | Ví dụ Local | Ví dụ Production | Mô tả |
|---|---|---|---|
| `urls.business_base` | `http://localhost:3001` | `https://business.example.com` | URL trang quản trị Amoz Business |
| `urls.restaurant_website` | `http://localhost:3003` | `https://restaurant.example.com` | URL website nhà hàng (Kịch bản 1) |
| `urls.fashion_website` | `http://localhost:3003` | `https://fashion.example.com` | URL website thời trang (Kịch bản 2) |
| `urls.facebook_post_url` | `""` | `https://www.facebook.com/...` | URL bài đăng Facebook Page dùng cho Kịch bản 3 |

#### 2.3 Tài khoản & Thông tin khách hàng (`auth`)

| Biến | Mô tả |
|---|---|
| `auth.staff_email` | Email đăng nhập nhân viên/quản lý trên Business |
| `auth.staff_password` | Mật khẩu đăng nhập trên Business |
| `auth.customer_name` | Tên khách hàng khi đặt bàn/đặt hàng demo |
| `auth.customer_phone` | Số điện thoại khách hàng demo |
| `auth.customer_email` | Email khách hàng demo |
| `auth.customer_login_email` | *(Tùy chọn)* Email đăng nhập tài khoản khách trên website |
| `auth.customer_login_password` | *(Tùy chọn)* Mật khẩu đăng nhập tài khoản khách trên website |

#### 2.4 Địa chỉ giao hàng & Thanh toán (`shipping_address`, `vnpay_sandbox`)

| Biến | Mô tả |
|---|---|
| `shipping_address.province` | Tỉnh/Thành phố giao hàng (tùy chọn) |
| `shipping_address.district` | Quận/Huyện giao hàng (tùy chọn) |
| `shipping_address.ward` | Phường/Xã giao hàng (tùy chọn) |
| `shipping_address.street` | Địa chỉ chi tiết (tùy chọn) |
| `vnpay_sandbox.bank_code` | Mã ngân hàng VNPay sandbox (mặc định `"NCB"`) |
| `vnpay_sandbox.card_number` | Số thẻ test VNPay sandbox |
| `vnpay_sandbox.card_holder` | Tên chủ thẻ test |
| `vnpay_sandbox.expiry_date` | Ngày hết hạn thẻ test |
| `vnpay_sandbox.otp` | Mã OTP test |

#### 2.5 Cấu hình riêng từng kịch bản

| Nhóm | Biến | Mô tả |
|---|---|---|
| `scenario_1_restaurant` | `reservation_guests` | Số khách đặt bàn (mặc định `2`) |
| | `table_keyword` | *(Tùy chọn)* Tên/mã bàn cần chọn |
| | `menu_item_keyword` | *(Tùy chọn)* Tên món khách đặt trên website |
| | `add_dish_keyword` | *(Tùy chọn)* Tên món nhân viên thêm tại bàn |
| | `remove_dish_keyword` | *(Tùy chọn)* Tên món nhân viên hủy tại bàn |
| `scenario_2_fashion_website` | `product_keyword` | *(Tùy chọn)* Tên sản phẩm thời trang cần tìm |
| | `carrier` | Đơn vị vận chuyển: `"GHN"` hoặc `"GHTK"` |
| | `shipping_status` | Trạng thái giao hàng đích (mặc định `"delivered"`) |
| `scenario_3_facebook_order` | `business_base` | *(Tùy chọn)* Ghi đè URL Business riêng cho Kịch bản 3 |
| | `staff_email`, `staff_password` | *(Tùy chọn)* Ghi đè tài khoản nhân viên riêng cho Kịch bản 3 |
| | `post_caption` | Nội dung bài đăng Facebook mẫu |
| | `customer_comment` | Nội dung bình luận của khách hàng |
| | `carrier`, `shipping_status` | Đơn vị vận chuyển (`"GHN"`/`"GHTK"`) và trạng thái giao hàng |

---

## 3. Đăng nhập sẵn Facebook cho Kịch bản 3 (làm 1 lần)

Mở Chromium, tự đăng nhập tài khoản Facebook cá nhân (đóng vai khách hàng), sau đó quay lại terminal nhấn `ENTER` để lưu phiên vào `.fb-profile/`:

### Windows (PowerShell)

```powershell
.\save_fb_profile.ps1
```

Tham số tùy chọn:

| Tham số | Mặc định | Mô tả |
|---|---|---|
| `-ProfileDir` | `".fb-profile"` | Thư mục lưu persistent context |
| `-StartUrl` | `"https://www.facebook.com"` | URL mở sẵn khi đăng nhập |

Ví dụ:

```powershell
.\save_fb_profile.ps1 -ProfileDir ".fb-profile" -StartUrl "https://www.facebook.com"
```

### Linux / macOS (bash / zsh)

Dùng trực tiếp `robot` (không cần cài PowerShell):

```bash
mkdir -p .fb-profile
FB_PROFILE="$(pwd)/.fb-profile"
cat <<EOF > /tmp/amoz_fb_login_helper.robot
*** Settings ***
Library    Browser

*** Test Cases ***
Login Facebook And Save Persistent Profile
    Set Browser Timeout    30m
    New Persistent Context    userDataDir=${FB_PROFILE}    browser=chromium    headless=False
    Go To    https://www.facebook.com
    Log To Console    \n[INFO] Hay dang nhap Facebook trong trinh duyet vua mo.
    Log To Console    [INFO] Khi xong, quay lai terminal nhan ENTER de luu va dong: ${FB_PROFILE}
    Evaluate    __import__('builtins').input('')
    Close Context
EOF
.venv/bin/robot --output NONE --log NONE --report NONE /tmp/amoz_fb_login_helper.robot
rm -f /tmp/amoz_fb_login_helper.robot
```

---

## 4. Hướng dẫn chạy lệnh thực thi

### Tham số của `run_demo.ps1`

| Tham số | Bắt buộc | Mặc định | Mô tả |
|---|---|---|---|
| `-Env` | Không | `local` | Chọn môi trường: `local` hoặc `prod` (tự đọc `config/env.<Env>.yaml`, fallback `config/env.yaml`) |
| `-Suite` | Không | `tests` | Thư mục suite, 1 file `.robot`, hoặc danh sách file cách nhau bởi dấu phẩy `,` (khi dùng `-Parallel`) |
| `-ConfigFile` | Không | `""` | Đường dẫn file YAML tùy chỉnh (ghi đè tự động chọn theo `-Env`) |
| `-WebsiteUrl` | Không | `""` | Ghi đè nhanh URL website qua biến `WEBSITE_URL_OVERRIDE` |
| `-Parallel` | Không | `false` | Chạy song song nhiều file `.robot` cùng lúc |
| `-Headless` | Không | `false` | Ghi đè chạy trình duyệt ẩn qua biến `HEADLESS_OVERRIDE` |

### 4.1 Chạy ở Local (tuần tự trên cổng 3003)

Vì local thường dùng chung cổng `3003` cho một website tại một thời điểm, hãy chạy lần lượt từng kịch bản:

```powershell
# Kịch bản 2: Bật website thời trang trên localhost:3003 rồi chạy
.\run_demo.ps1 -Env local -Suite tests\02_fashion_website_demo.robot

# Kịch bản 1: Chuyển sang website nhà hàng trên localhost:3003 rồi chạy
.\run_demo.ps1 -Env local -Suite tests\01_restaurant_demo.robot

# Kịch bản 3: Facebook order (yêu cầu đã chạy save_fb_profile.ps1 trước)
.\run_demo.ps1 -Env local -Suite tests\03_facebook_order_demo.robot
```

Ghi đè nhanh URL website hoặc chạy ẩn:

```powershell
.\run_demo.ps1 -Env local -Suite tests\02_fashion_website_demo.robot -WebsiteUrl "http://localhost:3003"
.\run_demo.ps1 -Env local -Suite tests\02_fashion_website_demo.robot -Headless
```

### 4.2 Chạy trên Production

```powershell
# Chạy tuần tự toàn bộ suite
.\run_demo.ps1 -Env prod

# Chạy song song toàn bộ các suite trong tests/
.\run_demo.ps1 -Env prod -Parallel

# Chạy song song chỉ Kịch bản 1 và Kịch bản 2
.\run_demo.ps1 -Env prod -Parallel -Suite "tests\01_restaurant_demo.robot,tests\02_fashion_website_demo.robot"

# Dùng file config riêng
.\run_demo.ps1 -Env prod -ConfigFile config\env.custom.yaml -Suite tests\01_restaurant_demo.robot
```

### 4.3 Chạy trực tiếp bằng `robot` (Linux / macOS / Windows nâng cao)

Trên **Linux / macOS**, dùng `.venv/bin/robot` trực tiếp (hoặc `pwsh` nếu máy đã cài PowerShell 7):

```bash
TS=$(date +%Y%m%d_%H%M%S)

# Chạy 1 kịch bản ở Local
.venv/bin/robot \
  --outputdir "results/${TS}" \
  --variablefile config/env.local.yaml \
  --variable "VIDEO_DIR:videos/${TS}" \
  tests/01_restaurant_demo.robot

# Chạy 1 kịch bản ở Production (ghi đè chạy ẩn trên server không có GUI)
.venv/bin/robot \
  --outputdir "results/${TS}" \
  --variablefile config/env.prod.yaml \
  --variable "VIDEO_DIR:videos/${TS}" \
  --variable "HEADLESS_OVERRIDE:True" \
  tests/02_fashion_website_demo.robot

# Chạy song song Kịch bản 1 & 2 ở Production (bash/zsh)
mkdir -p "results/${TS}/01_restaurant_demo" "videos/${TS}/01_restaurant_demo" \
         "results/${TS}/02_fashion_website_demo" "videos/${TS}/02_fashion_website_demo"

.venv/bin/robot --outputdir "results/${TS}/01_restaurant_demo" \
  --variablefile config/env.prod.yaml \
  --variable "VIDEO_DIR:videos/${TS}/01_restaurant_demo" \
  tests/01_restaurant_demo.robot &

.venv/bin/robot --outputdir "results/${TS}/02_fashion_website_demo" \
  --variablefile config/env.prod.yaml \
  --variable "VIDEO_DIR:videos/${TS}/02_fashion_website_demo" \
  tests/02_fashion_website_demo.robot &

wait
```

Trên **Windows (PowerShell)**:

```powershell
.\.venv\Scripts\robot.exe `
  --outputdir results\manual `
  --variablefile config\env.local.yaml `
  --variable VIDEO_DIR:videos\manual `
  tests\01_restaurant_demo.robot
```

---

## 5. Xem kết quả & video

Sau mỗi lần chạy, kết quả được lưu theo `<timestamp>` (`yyyyMMdd_HHmmss`):

- **Chạy đơn / tuần tự:**
  - Video: `videos\<timestamp>\*.webm`
  - Báo cáo HTML: `results\<timestamp>\report.html`
  - Log chi tiết: `results\<timestamp>\log.html`
- **Chạy song song (`-Parallel`):**
  - Video: `videos\<timestamp>\<ten_suite>\*.webm`
  - Báo cáo HTML: `results\<timestamp>\<ten_suite>\report.html`
  - Stdout/Stderr log: `results\<timestamp>\<ten_suite>\stdout.log`, `stderr.log`

---

## 6. Xử lý lỗi thường gặp

- **`Virtual environment not found`:** Chưa tạo `.venv` — quay lại Bước 1 để tạo `.venv` và cài `requirements.txt`.
- **`Config file 'config/env.<Env>.yaml' not found`:** Chưa copy file mẫu — chạy lệnh `Copy-Item` ở Bước 2.
- **Kịch bản 3 yêu cầu đăng nhập Facebook lại:** Chạy lại `.\save_fb_profile.ps1` và nhấn `ENTER` trong terminal sau khi đã đăng nhập xong.
- **Kịch bản 1/2 lỗi khi chạy `-Parallel` ở Local:** Do cả 2 dùng chung cổng `3003`, hãy chạy tuần tự từng suite ở Local hoặc dùng `-Parallel` với môi trường Production có URL riêng.
