# Sao lưu và khôi phục trên Operations Web

Admin mở **Sao lưu & khôi phục** từ thanh điều hướng hoặc `/admin-home?section=backups`. Mục **Chỉnh lịch** lưu giờ Việt Nam và tần suất hằng ngày, hằng tuần hoặc hằng tháng. Mặc định là hằng ngày lúc 02:00 và đang tắt. Với lịch tháng, nếu ngày được chọn vượt số ngày của tháng, lịch chạy vào ngày cuối tháng.

Supabase Cron kiểm tra lịch mỗi phút. Khi đến hạn, nó đưa yêu cầu vào hàng đợi dùng chung với **Sao lưu ngay**. Chỉ một tác vụ được chờ hoặc chạy tại một thời điểm. Nếu có tác vụ đang hoạt động, Cron giữ lịch đến hạn để xử lý khi hàng đợi rảnh. Sau đó lịch tiến đến mốc tương lai gần nhất. Các mốc bỏ lỡ nhiều ngày được gộp. Tắt hoặc đổi lịch ảnh hưởng các mốc chưa xếp hàng.

Dịch vụ sao lưu chạy trên máy chủ và lưu bản sao mã hóa trong bucket R2 riêng tư `giaohang-db-backups`. Admin có thể đóng web sau khi gửi yêu cầu. Khi không nhận được tín hiệu của dịch vụ trong hai phút, màn hình báo **Chưa kết nối**. Nếu tác vụ theo lịch chưa được nhận sau hai phút kể từ giờ hẹn, màn hình báo **Trễ lịch**. Mở bản sao thành công để xem nơi lưu, dung lượng, SHA-256 hoặc gửi yêu cầu khôi phục.

## Nơi lưu và khả năng phục hồi

Bucket mới nằm trong tài khoản Cloudflare của GiaoHang, ở vùng APAC. Truy cập công khai qua `r2.dev` đã tắt. Dịch vụ dùng `pg_dump` tạo file nhất quán, dùng `age` mã hóa bằng khóa công khai rồi tải file `.dump.age` lên R2. Sau khi đọc lại và đối chiếu SHA-256 của file mã hóa, dịch vụ ghi trạng thái hoàn tất lên Supabase. File tạm được xóa khi tác vụ kết thúc. Bản cũ tạo bằng launcher Windows vẫn tra theo nơi lưu cũ.

Object key gồm mã project, ngày giờ UTC, mã tác vụ và UUID. Nếu Supabase gặp sự cố, vận hành có thể liệt kê bản sao trực tiếp trong bucket. Metadata `sha256` đi kèm từng object để đối chiếu khi tải về. Giữ khóa bí mật `age` trong kho bảo mật của đơn vị và lưu thông tin truy cập phục hồi ngoài project Supabase.

## Triển khai

### GitHub Actions

Workflow được phát hành trên nhánh `main` của [repo runner riêng tư](https://github.com/0kcung2013/giaohang-backup-runner). Chỉ cần sao chép workflow `tool/backup-github/database-backup.yml` vào `.github/workflows/database-backup.yml` và bốn file worker trong `tool` khi cập nhật repo runner. Workflow chỉ có quyền đọc nội dung repo, nhận mã tác vụ cụ thể, rồi chạy container một lần. Tệp sao lưu đi thẳng vào R2 và container được thu hồi khi chạy xong.

1. Tại [Actions secrets and variables](https://github.com/0kcung2013/giaohang-backup-runner/settings/secrets/actions), thêm ba repository secrets `PGPASSWORD` (mật khẩu PostgreSQL GiaoHang), `BACKUP_R2_ACCESS_KEY_ID` và `BACKUP_R2_SECRET_ACCESS_KEY` (cặp khóa của bucket backup).
2. Kiểm tra các repository variables `PGHOST`, `PGUSER`, `BACKUP_PROJECT_REF`, `BACKUP_R2_ACCOUNT_ID` và `BACKUP_AGE_RECIPIENT`. Chúng đã được cấu hình cho project hiện tại. Khóa giải mã X25519 được giữ tại `%LOCALAPPDATA%\GiaoHangBackup\recovery\giaohang-r2-x25519-key.txt` trên máy quản trị. Sao thêm một bản vào kho bảo mật để phục hồi khi mất máy. GitHub chỉ cần khóa công khai.
3. Tạo [fine-grained GitHub token](https://github.com/settings/personal-access-tokens/new) giới hạn vào repo `giaohang-backup-runner` với quyền **Actions → Read and write**. Lưu giá trị trong Supabase Vault của GiaoHang với tên `backup_github_dispatch_token`. Supabase giữ khóa trong Vault và dùng HTTPS từ Cron để kích hoạt workflow. Chỉ mã tác vụ được gửi trong payload. [Quyền workflow dispatch](https://docs.github.com/en/rest/actions/workflows#create-a-workflow-dispatch-event)
4. Migration `20261202140000_github_backup_dispatch.sql` cập nhật Cron để kiểm tra hàng đợi mỗi phút, gửi yêu cầu cho workflow và ghi nhận mã HTTP. Cron thử tối đa ba lần, cách nhau ít nhất mười phút cho cùng tác vụ. Repo được đặt trong `private.backup_schedule.github_repository`. Tác vụ thủ công vẫn gửi được khi lịch tự động đang tắt.
5. Phát hành Operations Web, chọn **Sao lưu ngay**, kiểm tra workflow thành công, đối chiếu object trên R2 và thử khôi phục vào database cách ly. Sau đó bật lịch, kiểm tra lần chạy theo lịch đầu tiên và theo dõi hạn mức GitHub Actions.

### Máy chủ chạy liên tục

1. Áp dụng các migration `admin_backup_inventory`, `manual_backup_jobs`, `admin_backup_schedule` và `backup_r2_archive` theo thứ tự. Lịch được lưu trong bảng private riêng vì cấu hình và trạng thái kết nối cần tồn tại độc lập với vòng đời bản sao. RPC chỉ cho Admin xem và chỉnh lịch. Sau đó phát hành Operations Web.
2. Dùng máy chủ chạy liên tục với ổ đĩa mã hóa và giới hạn quyền truy cập file tạm. Đặt kết nối **Direct connection** hoặc **Session pooler** theo thông số từ Supabase Connect. Dịch vụ cần `PGHOST`, `PGPORT`, `PGDATABASE`, `PGUSER` và `PGPASSFILE`. Tài khoản PostgreSQL cần đọc schema public, private, auth kể cả bảng có RLS và đọc/cập nhật hàng đợi cùng trạng thái máy chủ. File libpq chứa mật khẩu cần được user chạy container đọc với quyền `0600` trên Linux. Dịch vụ giữ advisory lock theo session.
3. Tạo khóa R2 quyền **Object Read & Write**, giới hạn vào `giaohang-db-backups`. Đặt `BACKUP_R2_ACCOUNT_ID`, `BACKUP_R2_BUCKET=giaohang-db-backups`, `BACKUP_R2_ACCESS_KEY_ID`, `BACKUP_R2_SECRET_ACCESS_KEY` và `BACKUP_PROJECT_REF` trong môi trường của dịch vụ. Tạo khóa `age` bằng `age-keygen` trên máy được kiểm soát. Chỉ cấu hình phần khóa công khai dạng `age1…` trong `BACKUP_AGE_RECIPIENT`. [Tài liệu cấp quyền R2](https://developers.cloudflare.com/r2/api/tokens/)
4. Chạy service container với chính sách tự khởi động lại. File `backup-worker.env` trên máy chủ chứa biến từ bước 2 và 3 cùng `PGPASSFILE=/run/backup-pgpass`. Giới hạn quyền đọc file cấu hình. Ổ lưu tạm cần đủ dung lượng cho file PostgreSQL và file mã hóa trong cùng lúc.

   ```sh
   docker build -f tool/backup-worker.Dockerfile -t giaohang-backup tool
   docker run -d --name giaohang-backup --restart unless-stopped \
     --env-file /path/to/backup-worker.env \
     --mount type=bind,src=/path/to/pgpass,dst=/run/backup-pgpass,readonly \
     giaohang-backup
   ```

   Tương đương có thể chạy `python tool/manual_backup_worker.py --serve` dưới trình quản lý dịch vụ hiện có. Cần Python 3.11+, `psycopg[binary]==3.3.9`, `boto3==1.44.17`, `age`, PostgreSQL client 17 hoặc bản tương thích với server và `BACKUP_DIRECTORY` trỏ đến thư mục tạm riêng. Thiết lập `PGSSLMODE=verify-full` và `PGSSLROOTCERT` cho CA Supabase. Bundle công khai mặc định lấy từ [Supabase CLI](https://github.com/supabase/cli/tree/db9167e6156169ae9f12cf92e62fc4cfa2df7edb/apps/cli/src/command-internal/supabase-ca-templates). Dừng launcher demo Windows trước khi chuyển sang dịch vụ máy chủ.
5. Kiểm tra mục **Máy chủ sao lưu** hiển thị **Đang kết nối**. Bấm **Sao lưu ngay**, đối chiếu object trong R2 và khôi phục thử trong môi trường cách ly. Sau đó bật lịch trong Admin và kiểm tra lần chạy tự động đầu tiên.

## Dữ liệu và xử lý sự cố

- Bản sao custom-format chứa schema và dữ liệu public, private và auth tại snapshot nhất quán của pg_dump. Roles, quyền GRANT, extensions, cron, secrets, cấu hình Supabase và kho tệp có phương án khôi phục riêng. GPS và ảnh R2 tiếp tục theo chính sách lưu hiện có.
- Lịch sử phân biệt bản **Theo lịch**, **Thủ công** và bản do **Supabase** quản lý. Danh mục Supabase có thể đồng bộ riêng bằng `node tool/sync_admin_backups.mjs` mỗi giờ. Tác vụ này dùng `SUPABASE_PROJECT_REF`, `SUPABASE_ACCESS_TOKEN` với quyền `backups_read` và `SUPABASE_SERVICE_ROLE_KEY`.
- Nếu trễ lịch, kiểm tra container, kết nối DB và lần chạy của `giaohang-backup-schedule` trong Supabase Cron. Nếu tạo file thất bại, kiểm tra log, dung lượng trống, quyền ổ đĩa và phiên bản pg_dump. Lần khởi động sau đánh dấu tác vụ bị gián đoạn là thất bại. Admin có thể gửi yêu cầu thủ công mới sau khi đã xử lý nguyên nhân.
- Bucket chưa bật quy tắc xóa theo tuổi của bản sao. Chốt thời hạn giữ dựa trên dung lượng và yêu cầu khôi phục trước khi cấu hình lifecycle R2. Nếu database được khôi phục về mốc cũ, đối soát object key và metadata trực tiếp trong R2 trước khi kích hoạt lại lịch.

## Khôi phục

Vận hành đọc `private.backup_restore_requests` theo `requested_at` trong SQL Editor có quyền. Ghi mã yêu cầu vào biên bản ngoài database. Khôi phục thử trong môi trường tương thích đã cách ly, vô hiệu hóa cron, thông báo, thanh toán và phân công trước khi cho phép kết nối ra ngoài.

Tải object bằng quyền đọc R2, đối chiếu kích thước và SHA-256 rồi giải mã bằng `age --decrypt --identity <file-khoa> --output <file.dump> <file.dump.age>`. Dùng `pg_restore --list <file.dump>` để lập danh sách phục hồi. Điều chỉnh các mục tạo schema hoặc đối tượng đã có trên môi trường đích, rồi dùng `pg_restore --exit-on-error --single-transaction --no-owner --no-acl --use-list <restore.list> --dbname <isolated_db> <file.dump>`. Phối hợp migration và quyền của schema auth do Supabase quản lý. Kiểm tra đơn đang giao, sổ ví và tham chiếu ảnh. Ghi kết quả thử vào `outcome`, đặt `verified_at` theo giờ server và đổi `status` thành `verified`.

Trước khôi phục thật, đối soát đơn và giao dịch phát sinh sau mốc phục hồi, ghi rõ trường hợp chưa xác định, rồi xác nhận thời gian bảo trì và cách xử lý phát sinh với người phụ trách. Sau khi xử lý, ghi kết quả và chuyển trạng thái sang `completed` hoặc `declined`.

## Kiểm thử

Chạy `supabase/tests/admin_backup_schedule.sql` để kiểm tra tần suất, tháng ngắn, quyền Admin và việc tránh xếp trùng. Script rollback dữ liệu thử và cần chạy khi hàng đợi trống. Bộ kiểm thử trước đó gồm `admin_backup_inventory.sql` và `manual_backup_jobs.sql`. Trên web, kiểm tra lần chạy kế tiếp, vòng đời tác vụ và yêu cầu khôi phục.
