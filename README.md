# XO Game

Web game caro cho campaign Tayo X-O. HTML/CSS/JS thuần, không cần build. Link chơi là `index.html` ở thư mục gốc.

## Có gì trong game
- **Teaser mở đầu 15 giây:** chạm để vào, rồi 6 cảnh tự chạy (đối đầu X vs O, Tayo X, Tayo O, giương cung bắn, nối quân thắng, bảng vàng và nút Chơi ngay). Có nút "Bỏ qua" ở góc trên. Chữ quảng cáo sửa trong `index.html` (khối `#intro`), mốc giây sửa ở `Intro.CUES` trong `js/app.js`.
- **Sảnh 3 bước:** Hình thức chơi (Với máy, Với bạn) → Mức độ (Dễ, Vừa, Khó) → Sân và bàn cờ → Vào trận. Chơi với bạn thì mức độ đổi luật ở sân bắn cung: gió mạnh dần, mức Khó bia quay 2 mặt.
- **Bảng vàng X vs O:** số trận thắng của mỗi phe trong ngày, làm mới mỗi ngày, lưu và đọc từ Supabase (bảng `bang_vang`).
- **Nhạc và âm thanh làm từ file** (thư mục `assets/audio/`): `teaser.mp3` là nhạc nền teaser (60 giây, lặp liền mạch, các cảnh teaser khớp theo ô nhịp 1,5 giây); `win.mp3` phát khi thắng ván; `lose.mp3` khi thua ván; `bonus.mp3` khi nhận điểm thưởng khảo sát; `unlock.mp3` khi bạn bè vào phòng và khi chọn phe. Đổi file hoặc âm lượng ở `CONFIG.music`, `CONFIG.sfx`, `CONFIG.musicVolume`, `CONFIG.sfxVolume` trong `js/app.js`. Để trống một mục thì game dùng tiếng tự tạo thay thế.
- **Khảo sát:** mỗi lần vào game hỏi 1 lần sau ván đầu; ai đã trả lời thì không hỏi lại.
- **Chọn phe X hoặc O.** Giao diện đổi màu theo phe, thắng thì cộng điểm cho phe.
- **Sân bắn cung (sân chính):** góc nhìn người bắn, bàn cờ dựng ở xa. Chạm giữ rồi kéo xuống để giương cung, kéo trái phải canh hướng, kéo sâu để bắn cao, thả tay để bắn. Có gió và tay rung nhẹ. Ra ngoài hoặc trúng ô đã có quân là mất lượt.
- **Sân cổ điển:** chạm để đặt quân.
- **Không có hòa:** bàn 3×3 mỗi người chỉ giữ 3 quân, quân cũ nhất biến mất. Bàn 5×5, 7×7 kín bàn thì tự thêm 1 ô ở cả bốn phía.
- **Bàn 8×8 mở rộng:** nối 5 quân để thắng. Có 4 quân liên tiếp vướng mép (hoặc kín bàn) thì bàn tự mở rộng.
- **Chơi với máy** (Dễ, Vừa, Khó; cấp Khó tính trước nhiều nước, và ở sân bắn cung thì bia quay tròn, chơi được cả 2 mặt) hoặc **chơi với bạn**: mời qua link, nhập mã phòng 4 ký tự, hoặc chơi chung 1 máy.
- **Màn thắng:** chữ X hoặc O của bên thắng phóng to, rồi thu nhỏ bay vào gói bánh của phe đó, sau đó hiện kết quả.
- **Âm thanh và hiệu ứng:** tiếng đặt quân, bắn cung, thắng thua; pháo giấy, tia văng, rung bàn.
- **Khảo sát sau ván đầu:** nhóm tuổi, giới tính, chấm điểm Tayo X và Tayo O (5 emoji).
- **Data về Supabase:** khảo sát, ván chơi và sự kiện được gửi về Supabase (có xác nhận đã lưu, gửi lại khi lỗi). Cách tạo bảng: `tools/supabase.sql`. Game không còn gửi gì về Google Sheet.

## Thư mục
| Đường dẫn | Nội dung |
|---|---|
| `index.html` | Khung trang, các màn hình |
| `css/style.css` | Giao diện. Màu chỉnh ở `:root` đầu file |
| `js/app.js` | Toàn bộ logic. Chỉnh nhanh ở `CONFIG` đầu file |
| `assets/` | Logo, slogan, quân X/O. Đổi hình: thay file cùng tên |
| `vendor/peerjs.min.js` | Thư viện kết nối 2 máy (PeerJS, giấy phép MIT) |
| `tools/supabase.sql` | Lệnh tạo bảng và hai hàm ghi/đọc data trên Supabase |
| `.github/workflows/` | Lịch tự động 3 ngày một lần gọi vào Supabase để dự án gói miễn phí không bị tạm ngưng (chỉ chạy khi nằm trên nhánh `main`) |

## Chơi với bạn hoạt động thế nào
Hai máy nối trực tiếp với nhau qua PeerJS, dùng máy chủ ghép nối miễn phí của PeerJS. Không cần máy chủ riêng.
Với một số mạng công ty hoặc mạng di động chặn kết nối trực tiếp, phòng có thể không vào được; khi đó dùng "Chơi chung 1 máy".

## Nguồn âm thanh
| File | Nguồn | Giấy phép |
|---|---|---|
| `assets/audio/teaser.mp3` | "160BPM Electronic Loop" của RUOK, [OpenGameArt](https://opengameart.org/content/160bpm-electronic-loop) | CC0 1.0: dùng, cắt, chỉnh tự do, kể cả thương mại, không cần ghi tên |
| `assets/audio/win.mp3`, `lose.mp3`, `bonus.mp3`, `unlock.mp3` | Mixkit (mixkit.co): "Completion of a level", "Player losing or failing", "Winning an extra bonus", "Unlock game notification" | Giấy phép Mixkit. Cần kiểm tra lại điều khoản và giữ trang tải về làm bằng chứng |

## Cân bằng thắng thua
Chỉnh trong `CONFIG` ở đầu `js/app.js`:
- `blunder`: xác suất máy đi nhầm ở từng mức (Dễ 0,65 · Vừa 0,35 · Khó 0,18). Số càng cao máy càng dễ thua.
- `aim`: độ chính xác của máy ở sân bắn cung; tự giảm khi bàn lớn.
- `points`: điểm thắng theo mức, và `lose` là điểm cố gắng khi thua.

Sau khi mở, xem tỉ lệ người thắng máy theo mức bằng câu lệnh này trong Supabase (SQL Editor). Mục tiêu ước lượng: Dễ 65–75%, Vừa 45–55%, Khó 20–30%:

```sql
select mode, size, arena, count(*) as so_van,
       round(100.0 * count(*) filter (where result = 'win') / count(*)) as pct_nguoi_thang
from van_dau where mode like 'may_%'
group by mode, size, arena order by mode, size;
```

## Hiệu năng và kích thước bàn cờ
- Màn hình thắng/thua chỉ dùng chuyển động nhẹ (hình đã vẽ sẵn quầng sáng `assets/fx-*.webp`), và tự tạm dừng các hoạt cảnh khác khi đang chạy.
- Máy chạy dưới khoảng 40 khung hình/giây sẽ tự bật chế độ nhẹ (bỏ pháo giấy, vòng sáng, nền nhấp nháy).
- Bàn cờ tự to theo màn hình. Máy tính bảng nằm ngang chia 2 cột: thanh điều khiển bên trái, bàn cờ chiếm cả chiều cao bên phải.

## Trang báo cáo
- Địa chỉ: `<link game>/bao-cao/` (ví dụ `https://orionvina.github.io/X-O-Game/bao-cao/`). Nhập mật khẩu là xem được, số liệu tự làm mới mỗi 30 giây. Mở thêm `#demo` ở cuối địa chỉ để xem bố cục bằng số mẫu.
- Mật khẩu đặt trong Supabase (SQL Editor): xem đoạn "ĐẶT MẬT KHẨU" ở cuối `tools/supabase.sql`. Đổi mật khẩu thì chạy lại lệnh đó.
- Trang chỉ nhận số tổng hợp, không có dữ liệu từng người. Nhập sai mật khẩu 30 lần trong 15 phút thì trang bị khóa 15 phút.
- Mỗi lần đổi `tools/supabase.sql`, dán lại toàn bộ file vào SQL Editor và bấm Run (chạy lại nhiều lần không mất data).
- Đếm nguồn vào: thêm `?src=qr-x` (gói X) hoặc `?src=qr-o` (gói O) vào cuối đường dẫn trong mã QR. Link không kèm nguồn được tính là "Mở trực tiếp".
- "Người vào game" gồm mọi người đã mở trang, đã chơi ván hoặc đã trả lời khảo sát (người chơi chắc chắn đã mở trang, kể cả khi bản game cũ chưa ghi lượt mở trang). Trang báo cáo có ghi chú về ngày game bắt đầu ghi lượt mở trang.
- Game ghi thêm hai loại sự kiện cho báo cáo: `vao_game` (mỗi lần mở trang, đánh dấu người mới hay quay lại, kèm nguồn) và `phien` (số giây trang được mở và đang hiện trên màn hình).
