# BÁO CÁO BÀI TẬP LỚN MÔN DEVOPS
## Triển khai ứng dụng VIMARU News Portal (Website tin tức Trường Đại học Hàng hải Việt Nam)

---

## 1. Thông tin chung

| Hạng mục | Nội dung |
|---|---|
| **Tên đề tài** | Bài tập lớn DevOps — VIMARU News Portal |
| **Sinh viên thực hiện** | Hoàng Anh Tuấn — MSSV: `102204` *(thực hiện cá nhân)* |
| **Link GitHub Repository** | https://github.com/tunane1/vimaru-news-portal-102204 |
| **Phạm vi thực hiện** | Hoàn thành đầy đủ từ **Mốc 0 đến Mốc 4** *(Mốc 5 là tùy chọn — không thực hiện)* |

---

## 2. Mô tả kiến trúc hệ thống và giao tiếp giữa các service

Ứng dụng **VIMARU News Portal** được tổ chức theo kiến trúc microservice gồm **3 service độc lập** nằm tại 3 thư mục riêng ở gốc repository:

1. **`frontend/` (Port 3000)**:
   - Giao diện người dùng và trang quản trị (trang chủ, giới thiệu nhà trường, danh sách/chi tiết tin tức, thêm/sửa/xóa tin tức), xây dựng bằng React + Vite và phục vụ tĩnh qua `nginx:alpine` khi đóng gói Docker.
   - Không tự đọc/ghi dữ liệu; chỉ gọi HTTP API sang `backend` (`VITE_API_BASE_URL=http://localhost:4000/api`) và `auth-service` (`VITE_AUTH_BASE_URL=http://localhost:5000/api`).

2. **`backend/` (Port 4000)**:
   - REST API viết bằng Node.js (Express.js), cung cấp các endpoint `/api/pages`, `/api/news`, `/api/news/:id`.
   - Là nơi duy nhất đọc/ghi tệp `backend/data/news.json` đóng vai trò cơ sở dữ liệu (được mount volume `./backend/data:/app/data` khi chạy Docker để bảo toàn dữ liệu).
   - Các thao tác quản trị (`POST`, `PUT`, `DELETE /api/news`) yêu cầu JWT hợp lệ trong header `Authorization: Bearer <token>`.

3. **`auth-service/` (Port 5000)**:
   - Microservice xác thực viết bằng Node.js (Express.js) + `jsonwebtoken`, cung cấp endpoint `POST /api/auth/login`.
   - Kiểm tra mật khẩu quản trị (`ADMIN_PASSWORD`) và ký JWT token có thời hạn (`JWT_EXPIRES_IN=2h`).

### Sơ đồ giao tiếp giữa 3 service

```text
                        ┌──────────────────────┐
                        │   Người dùng (Web)   │
                        └──────────┬───────────┘
                                   │ HTTP (Port 3000)
                                   ▼
                        ┌──────────────────────┐
                        │      FRONTEND        │
                        │    (React + Nginx)   │
                        └────┬────────────┬────┘
                             │            │
     POST /api/auth/login    │            │  GET/POST/PUT/DELETE /api/news
     (nhận JWT token)        │            │  GET /api/pages (kèm Bearer JWT)
                             ▼            ▼
             ┌──────────────────┐      ┌──────────────────┐
             │   AUTH SERVICE   │      │     BACKEND      │
             │    Port 5000     │      │    Port 4000     │
             │  (Ký JWT bằng    │      │ (Verify JWT bằng │
             │   JWT_SECRET)    │      │ cùng JWT_SECRET) │
             └──────────────────┘      └────────┬─────────┘
                                                │ Đọc / Ghi (Volume)
                                                ▼
                                       ┌──────────────────┐
                                       │  data/news.json  │
                                       └──────────────────┘
```

### Cơ chế xác thực JWT dùng chung
- `auth-service` và `backend` cùng dùng chung một khóa bí mật `JWT_SECRET` khai báo trong tệp `.env` và truyền qua `docker-compose.yml`.
- Khi đăng nhập thành công, `auth-service` cấp JWT cho `frontend`. `frontend` lưu token này trên trình duyệt và đính kèm vào các yêu cầu thêm/sửa/xóa tin gửi tới `backend`.
- `backend` tự kiểm tra chữ ký JWT bằng `JWT_SECRET` dùng chung mà không cần gọi ngược sang `auth-service`.

---

## 3. Minh chứng thực hiện từ Mốc 0 đến Mốc 4

### 3.1. Mốc 0 — Chạy ứng dụng không cần Docker
- **Môi trường**: Windows + Node.js `v26.13.1`.
- **Các bước thực hiện**:
  1. Cài đặt gói phụ thuộc (`npm install`) trong cả 3 thư mục `auth-service/`, `backend/`, `frontend/`.
  2. Khởi chạy đồng thời 3 service trên 3 cửa sổ terminal riêng:
     - `cd auth-service && npm start` → chạy tại `http://localhost:5000`
     - `cd backend && npm start` → chạy tại `http://localhost:4000`
     - `cd frontend && npm run dev` → chạy tại `http://localhost:3000`
  3. Mở `http://localhost:3000`, xác nhận trang chủ/tin tức hiển thị dữ liệu lấy từ `backend` và đăng nhập quản trị thành công qua `auth-service`.
- **Ảnh minh chứng cần chèn**:
  - `[Chèn ảnh 1: Terminal chạy đồng thời backend (4000), auth-service (5000), frontend (3000) bằng Node.js thuần]`
  - `[Chèn ảnh 2: Trình duyệt hiển thị trang VIMARU News Portal tại http://localhost:3000 có dữ liệu tin tức]`

---

### 3.2. Mốc 1 — Đưa mã nguồn lên GitHub
- **Link repository**: https://github.com/tunane1/vimaru-news-portal-102204
- **Cấu trúc thư mục & `.gitignore`**:
  - Repository chứa 3 thư mục service độc lập (`frontend/`, `backend/`, `auth-service/`), thư mục tài liệu (`docs/`), `README.md` và `.gitignore`:
    ```gitignore
    node_modules/
    dist/
    build/
    .env
    *.log
    .vscode/
    ```
- **Quy trình nhánh và Pull Request (kết quả thực tế từ `git log --oneline --graph`)**:
  ```text
  *   9fd9bab Merge pull request #4 from tunane1/feature/backend
  |\
  | * d0b0d28 feat(backend): add news REST API service
  | * 8e930fc chore(backend): add package config
  * |   d37ea33 Merge pull request #3 from tunane1/feature/docs
  |\ \
  | * | db9720d docs: add project documents
  |/ /
  * |   8c34331 Merge pull request #1 from tunane1/feature/auth-service
  |\ \
  | * | 0c0b101 feat(auth-service): add JWT login service
  | * | d110ce0 chore(auth): add package config
  |/ /
  * |   eee632b Merge pull request #2 from tunane1/feature/frontend
  |\ \
  | * | 1bdb176 feat(frontend): add news portal UI
  | * | c89d1aa chore(frontend): add package config
  |/ /
  * 236cd9b chore: add .gitignore and update README
  ```
  - Toàn bộ mã nguồn được chia thành 4 nhánh tính năng (`feature/auth-service`, `feature/frontend`, `feature/docs`, `feature/backend`), chia commit theo từng phần việc và đưa vào `main` thông qua **4 Pull Request (#1, #2, #3, #4)** đã review và duyệt.
- **Ảnh minh chứng cần chèn**:
  - `[Chèn ảnh 3: Giao diện trang chính repository trên GitHub thể hiện cấu trúc thư mục và .gitignore]`
  - `[Chèn ảnh 4: Danh sách 4 Pull Request đã merge vào nhánh main trên GitHub]`

---

### 3.3. Mốc 2 — Đóng gói bằng Docker
- **Dockerfile riêng cho từng service**:
  - **`frontend/Dockerfile`**: Dùng multi-stage build — stage 1 dùng `node:22-alpine` chạy `npm ci` và `npm run build` (Vite); stage 2 dùng `nginx:alpine` copy `nginx.conf` (cấu hình `try_files $uri $uri/ /index.html`) và thư mục `dist/` sang `/usr/share/nginx/html`, expose port `80`.
  - **`backend/Dockerfile`**: Dùng `node:22-alpine`, chạy `npm ci --omit=dev`, copy `src/` và `data/`, đặt `ENV PORT=4000`, `DATA_DIR=/app/data`, expose port `4000`.
  - **`auth-service/Dockerfile`**: Dùng `node:22-alpine`, chạy `npm ci --omit=dev`, copy `src/`, đặt `ENV PORT=5000`, expose port `5000`.
  - Mỗi thư mục service đều có `.dockerignore` loại trừ `node_modules`, `dist`, `.env`, file log để giảm kích thước build context.
- **Kết quả build image thực tế (`docker images`)**:
  ```text
  REPOSITORY                               TAG         SIZE
  vimaru-news-portal-102204-frontend       latest      102MB
  vimaru-news-portal-102204-backend        latest      253MB
  vimaru-news-portal-102204-auth-service   latest      253MB
  ```
  *(Image `frontend` chỉ 102MB nhờ multi-stage build với `nginx:alpine`, không mang theo Node.js và `node_modules` vào image chạy thật).*
- **Điều phối đồng thời bằng `docker-compose.yml`**:
  - Chạy cả 3 service trong cùng mạng cầu nối `vimaru-network`, thiết lập `restart: unless-stopped`, nạp `JWT_SECRET`, `ADMIN_PASSWORD`, `JWT_EXPIRES_IN` từ tệp `.env`, và mount volume `./backend/data:/app/data` cho `backend`.
- **Ảnh minh chứng cần chèn**:
  - `[Chèn ảnh 5: Kết quả build các Dockerfile và lệnh docker images]`
  - `[Chèn ảnh 6: Kết quả chạy docker compose up -d --build và docker compose ps]`

---

### 3.4. Mốc 3 — Triển khai trên Windows
- **Môi trường**: Windows + Docker Desktop (`Docker version 29.10.1`).
- **Thực hiện**:
  - Chạy `docker compose up -d --build` tại thư mục dự án trên Windows.
  - Cả 3 container `vimaru-frontend` (`3000:80`), `vimaru-backend` (`4000:4000`), `vimaru-auth-service` (`5000:5000`) khởi chạy thành công.
  - Truy cập `http://localhost:3000` trên trình duyệt Windows: danh sách tin tức, thông tin nhà trường hiển thị đầy đủ; đăng nhập trang quản trị bằng mật khẩu `admin123` nhận JWT và thực hiện được thao tác thêm/sửa/xóa tin tức.
- **Ảnh minh chứng cần chèn**:
  - `[Chèn ảnh 7: Docker Desktop / PowerShell hiển thị 3 container đang Running trên Windows]`
  - `[Chèn ảnh 8: Trình duyệt trên Windows truy cập http://localhost:3000 và trang quản trị sau khi đăng nhập]`

---

### 3.5. Mốc 4 — Triển khai trên Linux (WSL2 Ubuntu)
- **Môi trường kiểm chứng thực tế**:
  - Hệ điều hành: `Linux MSI 6.18.58.1-microsoft-standard-WSL2 #1 SMP PREEMPT_DYNAMIC x86_64 GNU/Linux`
  - Docker Engine: `Docker version 29.1.3, build 29.1.3-0ubuntu4.1`
  - Docker Compose: `Docker Compose version 2.40.3+ds1-0ubuntu1` (`docker-compose-v2`)
- **Các bước thực hiện**:
  1. Clone mã nguồn vào filesystem Linux (`~/vimaru-news-portal-102204`), bổ sung các file Docker và `.env`, chuẩn hóa `.env` sang `LF` (`sed -i 's/\r$//' .env`).
  2. Chạy `docker compose up -d --build` và kiểm tra trạng thái container (`docker compose ps`):
     ```text
     NAME                  IMAGE                                    SERVICE        STATUS         PORTS
     vimaru-auth-service   vimaru-news-portal-102204-auth-service   auth-service   Up             0.0.0.0:5000->5000/tcp
     vimaru-backend        vimaru-news-portal-102204-backend        backend        Up             0.0.0.0:4000->4000/tcp
     vimaru-frontend       vimaru-news-portal-102204-frontend       frontend       Up             0.0.0.0:3000->80/tcp
     ```
  3. Kiểm tra giao tiếp 3 service trực tiếp trên Ubuntu bằng `curl`:
     - **Frontend (`http://localhost:3000`)**:
       ```text
       HTTP/1.1 200 OK
       Server: nginx/1.31.11
       Content-Type: text/html
       ```
     - **Backend (`GET http://localhost:4000/api/news` & `/api/pages`)**:
       ```json
       {"items":[{"id":1,"title":"Trường Đại học Hàng hải Việt Nam khai giảng năm học mới 2026-2027", ...}]}
       {"school":{"name":"Trường Đại học Hàng hải Việt Nam","shortName":"VIMARU", ...}}
       ```
     - **Auth Service (`POST http://localhost:5000/api/auth/login`)**:
       ```json
       {"token":"eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...","expiresIn":"2h"}
       ```
- **Ảnh minh chứng cần chèn**:
  - `[Chèn ảnh 9: Terminal Ubuntu (WSL2) chạy uname -a, docker compose ps và kết quả curl 3 service]`
  - `[Chèn ảnh 10: Trình duyệt truy cập http://localhost:3000 khi 3 container đang chạy trên WSL2 Ubuntu]`

#### Đối chiếu kết quả Mốc 4 (Linux / WSL2) với Mốc 3 (Windows)

| Tiêu chí | Mốc 3 (Windows — Docker Desktop) | Mốc 4 (Linux — WSL2 Ubuntu) |
|---|---|---|
| **Cấu hình Docker** | Dùng chung `Dockerfile`, `docker-compose.yml`, `.env` | Giống hệt Mốc 3, không cần chỉnh sửa logic ứng dụng |
| **Hoạt động & Cổng** | 3 container chạy trên cổng `3000`, `4000`, `5000`, giao tiếp và xác thực JWT bình thường | Kết quả hoạt động giống hệt Mốc 3 |
| **Cài đặt Compose** | Docker Desktop tích hợp sẵn lệnh `docker compose` | Docker Engine trên Ubuntu chưa có sẵn plugin Compose, cần cài thêm gói `docker-compose-v2` |
| **Ký tự xuống dòng `.env`** | Windows tạo tệp theo chuẩn `CRLF (\r\n)` | Cần chuyển `.env` sang chuẩn `LF (\n)` để tránh dính ký tự `\r` trong biến môi trường Linux |
| **Hiệu năng & Filesystem** | Chạy trên hệ thống tệp Windows | Đặt mã nguồn trong ext4 của Linux (`~/...`) cho tốc độ `npm ci` và build image nhanh hơn rõ rệt so với chạy từ `/mnt/c/...` |

---

## 4. Khó khăn gặp phải trong quá trình triển khai và cách khắc phục

| STT | Khó khăn / Lỗi gặp phải | Nguyên nhân | Cách khắc phục |
|---|---|---|---|
| 1 | PowerShell trên Windows báo lỗi `npm.ps1 cannot be loaded because running scripts is disabled` ở Mốc 0 | Chính sách `ExecutionPolicy` mặc định của Windows chặn chạy script `.ps1` | Dùng `npm.cmd` (hoặc chạy `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` trong PowerShell) |
| 2 | Lỗi `Permission to vuongtranplus/Devops_2026.git denied to tunane1 (403)` khi push file Docker lên GitHub | Thư mục làm việc cục bộ `Devops_2026` đang trỏ remote `origin` tới repo mẫu của giảng viên thay vì repo cá nhân | Chuyển các file Docker sang thư mục repo cá nhân `vimaru-news-portal-102204` (trỏ đúng `origin` của `tunane1`) rồi commit và push |
| 3 | Lệnh `docker compose` báo `unknown command` trên Ubuntu WSL2 ở Mốc 4 | Docker Engine cài trên Ubuntu chưa có plugin Compose v2; lệnh `docker-compose` lại trỏ sang file của Docker Desktop phía Windows | Cài trực tiếp gói `docker-compose-v2` trong Ubuntu (`apt-get install -y docker-compose-v2`) |
| 4 | Tệp `.env` khi copy từ Windows sang Linux chứa ký tự `\r\n` (CRLF) | Khác biệt chuẩn xuống dòng giữa Windows và Linux có thể làm sai giá trị `ADMIN_PASSWORD` / `JWT_SECRET` | Chuẩn hóa `.env` sang `LF` bằng `sed -i 's/\r$//' .env` rồi khởi tạo lại container bằng `docker compose up -d --force-recreate` |
| 5 | Hiệu năng build chậm nếu chạy trực tiếp từ `/mnt/c/...` trong WSL2 | Truy cập tệp qua giao thức 9P giữa WSL2 và ổ `C:\` của Windows có độ trễ I/O cao | Clone mã nguồn vào phân vùng ext4 của Ubuntu (`~/vimaru-news-portal-102204`) để build và chạy container |
