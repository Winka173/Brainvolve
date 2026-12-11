# Bàn giao triển khai Brainvolve

**Chụp trạng thái ngày 11/12/2026 (Asia/Saigon).** Repo là Brainvolve, tên hiển thị trong ứng dụng là Cognivia. Nhánh **main** được đẩy lên `git@github.com:Winka173/Brainvolve.git`. Nguồn yêu cầu là [đặc tả Cognivia](../COGNIVIA_MASTER_PROMPT.md), nhất là §09–11, §18–23. Quy ước cho agent nằm ở [AGENTS.md](../AGENTS.md). [Báo cáo audit](PRODUCTION_AUDIT.md) · [Task manifest](task_manifest.json) · [Lệnh tái hiện QA](NEXT_ACTIONS.md)

## Trạng thái đã đối chiếu

| Phạm vi | Trạng thái |
| --- | --- |
| Catalog trong manifest | **94/155 cơ chế chơi** gồm **25 trò miễn phí chơi được** và **69 trò premium chơi được trong debug preview, khóa trong bản mobile release**. Web và Windows dùng catalog miễn phí. Còn **61 cơ chế chưa có trong mã**. |
| Bộ kiểm thử | **555 test pass** trong lần chạy full suite có coverage ngày 11/12/2026, sau khi chốt SPA09. Tổng line coverage toàn bộ `lib/` là 39.287/50.046 dòng (78,5%). `shadow_match_rules.dart` đạt 111/114 dòng. |
| Phát hành | **No-go, 0 trò đạt nghiệm thu production.** Cơ chế chơi, trạng thái quyền truy cập và nghiệm thu production là ba số riêng trong manifest. |
| Phần đã có đủ cơ chế theo họ | Memory 20/20, Logic 20/20, Attention 15/15, Mathematics 20/20. Spatial đã chốt SPA01–SPA09. |

Agent nhận việc chạy `git status --short --branch` và `git log -1 --oneline` trước khi sửa. SPA09 Shadow Match đã được chốt: manifest `implemented_locked`, bằng chứng PNG trong `docs/audit-evidence/`, mục trong registry, audit, QA report, checklist và whitelist backup Android. [Audit SPA09](PRODUCTION_AUDIT.md#shadow-match-verification)

## Catalog tiếp theo · 61 cơ chế cần triển khai

**Open.** Tiếp tục **SPA10 Block Construction**. Xây lại mục tiêu voxel theo lớp và chấm theo ô chiếm chỗ. Kiểm tra thao tác thêm, xóa, đổi lớp, tập nghiệm hợp lệ và khôi phục công trình đang xây. Với các trò sau, lấy cơ chế và yêu cầu xác minh từng dòng từ §10. Danh sách dưới đây khớp hiệu giữa 155 ID trong đặc tả và 94 ID trong manifest. (path read) [Danh mục bắt buộc](../COGNIVIA_MASTER_PROMPT.md#10-complete-game-catalog--155-required-games)

| Họ | Số còn lại | Trò |
| --- | ---: | --- |
| Spatial | 6 | SPA10 Block Construction, SPA11 Maze Navigation, SPA12 Object Orientation, SPA13 Spatial Grid, SPA14 Shape Transformation, SPA15 Isometric Builder |
| Processing Speed | 8 | SPD03 Color Rush, SPD04 Rapid Sorting, SPD05 Symbol Sprint, SPD06 Flash Compare, SPD07 Speed Decision, SPD08 Number Rush, SPD09 Direction Rush, SPD10 Reflex Switch |
| Language | 13 | LAN03 Synonym Match, LAN04 Antonym Match, LAN05 Word Association, LAN06 Sentence Order, LAN07 Missing Word, LAN08 Reading Sprint, LAN09 Reading Comprehension, LAN10 Vocabulary Recall, LAN11 Spelling Challenge, LAN12 Grammar Fix, LAN13 Word Categories, LAN14 Verbal Analogy, LAN15 Context Clues |
| Problem Solving | 13 | PRB03 Pipe Connect, PRB04 Flow Network, PRB05 Sokoban, PRB06 Unblock, PRB07 Resource Planner, PRB08 Route Optimizer, PRB09 Bridge Builder, PRB10 Circuit Puzzle, PRB11 Sliding Puzzle, PRB12 Traffic Control, PRB13 Gear Puzzle, PRB14 Chain Reaction, PRB15 Limited Moves |
| Pattern | 13 | PAT03 Color Pattern, PAT04 Rhythm Pattern, PAT05 Symmetry, PAT06 Pattern Completion, PAT07 Mosaic Match, PAT08 Fractal Pattern, PAT09 Tile Pattern, PAT10 Visual Analogy, PAT11 Grid Transformation, PAT12 Hidden Rule, PAT13 Pattern Sorting, PAT14 Sequence Evolution, PAT15 Multi-Attribute Pattern |
| Multitasking | 8 | MUL02 Split Attention, MUL03 Air Traffic, MUL04 Train Dispatcher, MUL05 Kitchen Manager, MUL06 Dual Arithmetic, MUL07 Signal Manager, MUL08 Memory & Reaction, MUL10 Control Center |

Khi triển khai từng trò, dùng luật Dart thuần và có phiên bản cho seed và điểm. Giữ tương thích checkpoint cũ, diễn giải đúng kết quả từ thao tác người chơi, dùng bộ giải độc lập và kiểm tra dữ liệu sinh theo ngưỡng §11. Xác minh trên màn hình thực, gồm Practice, restore giữa lượt, Review và Result, bàn phím hoặc chạm phù hợp cơ chế, EN/VI, cỡ chữ 200% và chế độ giảm chuyển động khi có animation. Chỉ cập nhật manifest và số lượng sau khi có bằng chứng. [Game framework](GAME_FRAMEWORK.md) · [Quy tắc tính điểm](SCORING_MODEL.md) · [Ma trận accessibility](ACCESSIBILITY_MATRIX.md)

## Công việc ngoài catalog theo mức ưu tiên

1. **Open. P0 · AUD-004.** Đây là `nextTask` của audit, độc lập với `nextCatalogTask`. Triển khai bộ file backup tiến trình có giới hạn từng phần, kiểm tra đủ phần và tính nhất quán trước khi restore toàn bộ trong một giao dịch. Dùng fixture 10.001 phiên và phủ cả assessment, phiên đang chơi, Mind Garden và progression. CSV/JSON History nhiều phần đã có bằng chứng riêng dưới AUD-044. (target state checked) [AUD-004](PRODUCTION_AUDIT.md#aud-004) · [Lưu trữ](STORAGE_AND_MIGRATIONS.md)
2. **Open. P0 · AUD-002/003.** Hoàn tất catalog và ma trận chế độ tương thích theo `09. Lấp các luồng Daily/Quick/Deep Training, Skill Focus, Free Play, Endless, Zen, Time Attack, Daily/Weekly Challenge, Brain Marathon, Personal Best, Assessment, Campaign, Practice và Local Duel theo phạm vi đặc tả. Hoàn thành nghiệm thu `23 cho 10 reference games. Thêm ngân hàng fallback, CLI replay/batch và kiểm tra khả năng giải, độ khó và điểm cho các generator còn thiếu. (path read) [Nghiệm thu reference](REFERENCE_ACCEPTANCE.md) · [Content pipeline](CONTENT_PIPELINE.md)
3. **Open. P0 · AUD-005.** Hoàn thiện subscription, xác minh quyền premium và các trạng thái giá, pending, mua, khôi phục, hoàn tiền, grace, hết hạn. Cần cấu hình sản phẩm thật, môi trường sandbox và gói ký phù hợp cho Google Play và StoreKit. Hiện Android có bằng chứng probe kết nối riêng. (path read) [Subscription policy](SUBSCRIPTION_POLICY.md)
4. **Open. P0 · AUD-006.** Hoàn thiện CI, gói ký, trình cài đặt Windows, ma trận browser/WebView và QA release. Cần macOS/Xcode, thông tin ký do chủ dự án cung cấp và thiết bị iOS/Android vật lý. Xác minh quyền thông báo, lựa chọn tệp, StoreKit, TalkBack/VoiceOver, bàn phím, offline, audio và thời gian phản hồi. Đo p95 frame, cold start, bộ nhớ, pin, nhiệt, kích cỡ tải/cài đặt và giữ bằng chứng theo từng nền tảng. (path read) [Checklist phát hành](RELEASE_CHECKLIST.md)
5. **Open. P1/P2.** Hoàn thiện adaptation và hiệu chỉnh độ khó, onboarding, Train/Insights, mastery, campaign và nội dung Mind Garden. Mở rộng các bộ từ và tổ chức review độc lập EN/VI. Mở rộng phản hồi âm thanh và chuyển động, kiểm tra bản quyền và provenance của asset mới. Xác minh màn hình iOS, giao diện tương phản cao, 200% text và các luồng có dữ liệu cũ trên thiết bị mục tiêu. (path read) [Audit và ưu tiên](PRODUCTION_AUDIT.md) · [Adaptive difficulty](ADAPTIVE_DIFFICULTY.md) · [Mind Garden](GARDEN_ECONOMY.md) · [Manifest asset](../assets/manifest.json)
