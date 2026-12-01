# Cloudflare phía trước VPS, R2 cho ảnh công khai (Phase 2)

Ngày: 2026-12-01 · Trạng thái: bản nháp chờ chủ dự án duyệt · Bổ sung cho: `2026-11-20-phase2-backend-api-design.md` (§5, §6.8, §12) và be#47 (VPS, đã xong, PR booking-be#71) · Issue thực thi: [booking-be#75](https://github.com/thanhngochoang/booking-be/issues/75) (plan trong issue).

## 1. Vì sao

Chủ dự án (2026-11-30, 2026-12-01) muốn hai việc:
- **giảm chi phí hằng tháng**;
- **bớt phải tự vận hành server**.

Chủ dự án đã cân nhắc dời backend sang hệ sinh thái Cloudflare, và chốt dùng **cả ba**: Google, Cloudflare và VPS. Mỗi bên làm phần nó rẻ và ít phải trông nhất.

## 2. Mục tiêu, không làm, phản mục tiêu

**Mục tiêu**
1. Cloudflare đứng trước VPS: DNS, CDN, TLS ở biên, chống DDoS và tường lửa ứng dụng (gói miễn phí).
2. **Ảnh công khai** (`avatar`, `share`, `portfolio`, theo bảng `IMAGE_PURPOSES`) được phát từ **R2** qua tên miền riêng, có cache ở biên, không tốn băng thông ra.
3. Không đổi hợp đồng API, không sửa app: app vẫn tải ảnh bằng presigned POST lên kho trong nước như §6.8.
4. Bớt việc vận hành: không còn phải cấp chứng chỉ công khai, chống tấn công, sao lưu hay nhân bản ảnh công khai.

**Không làm**
- Không chuyển API, worker hay PostgreSQL ra khỏi VPS. Không dùng Workers, Durable Objects, Queues, D1 hay Hyperdrive.
- Không đổi Firebase Auth và FCM (vẫn là phần duy nhất của Google, như spec Phase 2).
- Không đổi luồng tải lên của app (không chuyển sang presigned PUT).

**Phản mục tiêu (dù chạy được vẫn coi là hỏng)**
- Ảnh gốc (còn siêu dữ liệu, có thể có toạ độ GPS) hoặc ảnh riêng tư (bàn giao, giấy tờ, chat, minh chứng) nằm trên R2 hoặc đi qua Cloudflare.
- R2 trở thành nơi duy nhất giữ một tệp: mất R2 phải khôi phục được từ kho trong nước.
- API hoặc worker đọc ảnh từ R2 để xử lý.

## 3. Các cách đã cân nhắc

| Cách | Mô tả | Chi phí/tháng (1k–10k MAU) | Đánh đổi |
|---|---|---|---|
| **A. VPS giữ lõi, Cloudflare phía trước, Google chỉ Auth + FCM (chọn)** | Như spec Phase 2. Thêm Cloudflare proxy, R2 cho ảnh công khai. | ~$15–35 | Vẫn còn một VPS phải cập nhật hệ điều hành và sao lưu PostgreSQL (be#47 đã tự động hoá). |
| B. Cloudflare chạy mã | Workers (viết lại Fastify sang Hono), Durable Objects thay SSE, Queues/Cron thay pg-boss, Hyperdrive tới Postgres thuê (Neon), R2 + Images | ~$25–80 | Viết lại tầng nền tảng mà spec Phase 2 đã chốt (giao dịch `SERIALIZABLE`, `LISTEN/NOTIFY`, pg-boss, `sharp`). Dữ liệu cá nhân nằm ngoài Việt Nam. |
| C. Chia đôi | VPS giữ dữ liệu; Workers lo ảnh và realtime | ≈ A | Hai môi trường chạy mã, hai nơi viết code, chỉ bớt được SSE. |

Đã bỏ: Google Cloud Run + Cloud SQL. Đắt hơn A (Cloud SQL tối thiểu ~$10–30 cộng Cloud Run) và không có vùng máy chủ ở Việt Nam.

**Kho ảnh** (chủ dự án chọn ngày 2026-12-01, sau khi được nhắc rằng ảnh người dùng cũng là dữ liệu cá nhân):
1. **Ảnh công khai lên R2, ảnh riêng tư và mọi ảnh gốc ở kho trong nước (chọn).**
2. Mọi ảnh lên R2: rẻ và ít vận hành nhất, nhưng mọi ảnh nằm ngoài Việt Nam.
3. Mọi ảnh ở trong nước, Cloudflare chỉ làm CDN: không sửa code, nhưng vẫn tự lo ổ đĩa và sao lưu ảnh.

## 4. Thiết kế

### 4.1 Sơ đồ

```
            App Flutter · Dashboard (trình duyệt)
                 │ HTTPS                          │ tải ảnh (presigned POST)
                 ▼                                ▼
  ┌──────── Cloudflare (proxy) ────────┐   s3.<miền>: chỉ DNS, không proxy
  │ api.<miền>, admin.<miền>           │            │
  │ TLS biên · WAF · DDoS · cache      │            │
  │ media.<miền> ─► R2 (ảnh công khai) │            │
  └───────────────┬────────────────────┘            │
                  │ TLS (Origin CA, Full strict)    │
                  ▼                                 ▼
  ┌───────────── VPS trong nước ───────────────────────────────┐
  │ Caddy ─► API (ROLE=api: HTTP, SSE) ─┐                       │
  │        ─► Dashboard (BFF)            ├─► PostgreSQL 16+PostGIS│
  │          Worker (ROLE=worker) ──────┘   (pg-boss, NOTIFY)    │
  │          │ sharp: xoá metadata, thumb, đóng dấu              │
  │          ├─► MinIO / S3 trong nước: ảnh gốc + mọi ảnh riêng tư│
  │          │    + bản đã xử lý của ảnh công khai (bản chính)    │
  │          └─► R2: bản sao ảnh công khai đã xử lý ─────────────┼──► media.<miền>
  └────────────────────────────────────────────────────────────┘
  Sao lưu: PostgreSQL (pgBackRest) + kho ảnh trong nước ─► nhà cung cấp thứ hai trong nước
  Google: Firebase Auth (đăng nhập, ID token) · FCM (push)
```

### 4.2 Dữ liệu nằm ở đâu

| Dữ liệu | Nơi lưu | Đi qua Cloudflare? |
|---|---|---|
| PostgreSQL (mọi bảng, kể cả số điện thoại, thanh toán) | VPS trong nước + bản sao lưu ở nhà cung cấp thứ hai trong nước | Chỉ phản hồi API được mã hoá đi qua proxy; Cloudflare không lưu (API trả `cache-control: no-store` cho dữ liệu riêng) |
| Ảnh gốc mới tải lên (mọi purpose) | Kho trong nước | Không (`s3.<miền>` chỉ DNS) |
| Ảnh riêng tư đã xử lý (`chat`, `delivery_sample`, `document`, `claim_proof`, …) | Kho trong nước, xem bằng presigned GET 1 giờ | Không |
| Ảnh công khai đã xử lý (`avatar`, `share`, `portfolio`) | **Bản chính** ở kho trong nước, **bản sao** ở R2 | Có, phát từ R2 qua `media.<miền>`, có cache |
| Token đăng nhập | Firebase Auth (Google) | — |

Ảnh công khai là nội dung người dùng tự chọn công khai. Vẫn cần luật sư xác nhận việc đặt bản sao ở R2 so với Nghị định 53/2022 và Luật dữ liệu cá nhân 91/2025 (xem §7).

### 4.3 Kho ảnh hai tầng (thay đổi code duy nhất)

`TieredMediaStore` cài interface `MediaStore` hiện có (`src/platform/media/s3.ts`). Nó bọc `primary` (kho trong nước) và `published` (R2, tuỳ chọn):

| Hàm | Làm gì |
|---|---|
| `presignPost`, `presignGet`, `head`, `get` | Chỉ trên `primary` |
| `put(key, …)` | Ghi `primary`. Nếu đoạn đầu của khoá là một purpose `visibility: 'public'` thì ghi thêm vào `published` |
| `delete(keys)` | Xoá trên `primary`; khoá của purpose công khai thì xoá cả trên `published` |
| `publicUrl(key)` | `PUBLIC_MEDIA_BASE/<khoá>` (tên miền R2 khi có `published`) |

- Không có `published` (local, dev chưa có R2) thì chạy y như hôm nay.
- `media.process` ghi bản đã xử lý bằng `put`, nên bản sao lên R2 tự động. Ảnh gốc tải bằng presigned POST không bao giờ qua `put`.
- Ghi R2 lỗi thì job ném lỗi và pg-boss thử lại. Tệp chỉ `ready` sau khi cả hai lần ghi thành công.
- Công cụ `npm run media:republish` chép lại mọi ảnh công khai `ready` từ kho trong nước sang R2. Dùng khi bật R2 cho môi trường đã có dữ liệu, hoặc khi mất R2.

### 4.4 Cloudflare trước Caddy

- **DNS:**
  - `api` và `admin` bật proxy;
  - `s3` chỉ DNS, để ảnh gốc không đi qua Cloudflare và không vướng giới hạn 100 MB mỗi request;
  - `media` là tên miền riêng của bucket R2.
- **TLS:**
  - chế độ Full (strict);
  - Caddy dùng chứng chỉ Cloudflare Origin CA cho `api` và `admin`;
  - `s3` giữ chứng chỉ ACME như hiện nay (không proxy).
- **IP thật của người dùng:** Caddy đặt `trusted_proxies` là dải IP của Cloudflare và `client_ip_headers CF-Connecting-IP`. API thấy đúng IP, cần cho giới hạn tần suất (be#28).
- **Chặn đi vòng qua Cloudflare:** không khoá cổng 443 theo IP được, vì `s3` dùng chung IP và cổng mà không đi qua proxy. Thay vào đó:
  - `api` và `admin` bật **Authenticated Origin Pulls**: Caddy chỉ nhận kết nối mang chứng chỉ client của Cloudflare (`client_auth require_and_verify` với CA origin-pull của Cloudflare);
  - gọi thẳng vào IP với tên `api` hay `admin` thì bị từ chối ở bước TLS;
  - danh sách dải IP Cloudflare (cho `trusted_proxies`) được một script làm mới hằng tuần.
- **SSE:** heartbeat 25 giây nhỏ hơn giới hạn 100 giây im lặng của Cloudflare. `text/event-stream` không bị đệm. Caddy đã có `flush_interval -1`.
- **Cache:**
  - quy tắc bỏ qua cache cho `api` và `admin`;
  - cache theo `Cache-Control` của đối tượng cho `media` (ảnh công khai là `public, max-age=31536000`).

### 4.5 Sao lưu và giám sát

- `backup-media.sh` chỉ nhân bản kho trong nước, đủ để khôi phục mọi thứ. R2 dựng lại bằng `media:republish`.
- Thăm dò `api.<miền>/v1/health` qua Cloudflare (đường người dùng đi) và thẳng vào origin (phân biệt lỗi Cloudflare với lỗi VPS).
- Cảnh báo hạn chứng chỉ origin (Origin CA dài hạn, nhưng vẫn theo dõi).

## 5. Chi phí ước tính

Giả định 50 GB ảnh ở 1.000 MAU và 200 GB ở 10.000 MAU, giá công khai tháng 12/2026.

| Khoản | 1.000 MAU | 10.000 MAU |
|---|---|---|
| VPS 4 vCPU / 8 GB (trong nước) | 210.000–600.000₫ (~$9–25) | như trước, hoặc nâng 8 GB → 16 GB khi cần |
| Sao lưu ở nhà cung cấp thứ hai trong nước | ~$3 | ~$5 |
| R2 (ảnh công khai đã xử lý, khoảng 40% dung lượng; 10 GB đầu miễn phí, sau đó $0,015/GB) | $0–1 | ~$1–2 |
| Cloudflare (DNS, proxy, CDN, WAF, TLS) | $0 (gói miễn phí) | $0 |
| Firebase Auth, FCM | $0 | $0 (đăng nhập email, Google, Facebook không tính phí; không dùng SMS) |
| **Tổng** | **~$15–30** | **~$20–35** |

Băng thông ảnh công khai (phần lớn lưu lượng) do R2 và cache biên chịu, không tính phí. VPS chỉ còn trả API và ảnh riêng tư.

## 6. Việc của chủ dự án (không phải code)

1. Tạo tài khoản Cloudflare, chuyển nameserver của tên miền về Cloudflare.
2. Tạo bản ghi DNS:
   - `api`, `admin`: bật proxy;
   - `s3`: chỉ DNS;
   - `media`: tên miền riêng của bucket R2 production.
3. Tạo bucket R2 cho `dev` và `production`, và một API token chỉ có quyền ghi vào đúng các bucket đó.
4. Tạo chứng chỉ Origin CA cho `api` và `admin`; bật SSL Full (strict) và Authenticated Origin Pulls (mức zone).
5. Bật quy tắc cache: bỏ qua cache cho `api` và `admin`.
6. Đưa token R2 và chứng chỉ Origin CA vào `.env` hoặc secret của từng máy (không commit).

## 7. Cần xác nhận

| Việc | Mặc định | Ai |
|---|---|---|
| Bản sao ảnh công khai trên R2 so với Nghị định 53/2022 và Luật 91/2025 | Chấp nhận cho ảnh người dùng tự công khai; ảnh gốc và ảnh riêng tư ở trong nước | luật sư |
| Phản hồi API đi qua proxy Cloudflare (không lưu, đã mã hoá) có tính là chuyển dữ liệu ra nước ngoài không | Không coi là lưu trữ | luật sư |

## 8. Để lại cho người viết plan

- Tên biến môi trường của R2 (đề xuất `R2_ENDPOINT`, `R2_BUCKET`, `R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`; `PUBLIC_MEDIA_BASE` giữ nghĩa cũ).
- Cách lấy và làm mới dải IP Cloudflare (tải danh sách công khai, kiểm tra trước khi áp).
- Thứ tự bật ở `dev` rồi `production`.
