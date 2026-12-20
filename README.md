# LINE AI 回覆 電腦版

讀 **LINE 電腦版（Windows）** 收到的訊息，用 AI 幫你擬好回覆。手機版「LINE AI 回覆」的電腦版本，**不分手機是安卓還是 iPhone 都能用**。

- 免安裝：用 Windows 內建的 PowerShell 執行，解壓縮就能用
- 不動滑鼠：用 Windows 的無障礙自動化讀 LINE 視窗、填字、送出，處理完會把你原本在用的視窗切回前面
- 預設用**本地模型**（Ollama），免費、不用 Key、訊息不會傳出電腦；也可以改用 Gemini
- 預設**擬稿模式**：AI 回覆放進輸入框，你看過按 Enter 才送出

## 下載

👉 [LINE-AI-PC.zip](https://github.com/steve19860004/line-pc-reply/releases/latest/download/LINE-AI-PC.zip)

## 使用方式

1. 安裝並打開 [LINE 電腦版](https://line.me/) 和 [Ollama](https://ollama.com/)
2. 解壓縮 LINE-AI-PC.zip
3. 第一次使用：點兩下「下載本地模型.bat」（qwen2.5:7b，約 4.7 GB）。Ollama 沒開的話程式會自動在背景打開
4. 點兩下「LINE AI 回覆.bat」，會開啟設定視窗（版面跟手機版一樣：①～⑨ 卡片）
5. 在 ⑥ 總開關按「▶ 開始監看」
6. 有人傳 LINE 給你，幾秒內擬好的回覆就會出現在那個聊天室的輸入框，右下角也會跳通知

LINE 主視窗要開著（可以放在其他視窗後面，不要關到工作列小圖示）。

## 設定（在視窗裡改，或用記事本開 設定.json）

| 項目 | 說明 |
|---|---|
| `mode` | `draft`＝擬稿（預設）；`auto`＝直接送出 |
| `provider` | `ollama`＝本地模型（預設）；`gemini`＝Google 雲端，要填 `api_key` |
| `ollama_model` | 本地模型名稱，預設 `qwen2.5:7b` |
| `persona` | AI 的口氣與規則 |
| `only_reply` | 有填就只回這些人 |
| `never_reply` | 永遠不回的聊天室 |
| `quick_replies` | 固定問題直接回、不用 AI，例如 `"地址": "我們在內湖，服務雙北"`、`"價目表": "保養一台 1500 起…"` |
| `wait_seconds` | 客人停止打字幾秒後才回，把連續幾句合起來看（預設 10） |
| `job_checklist` | 叫修／安裝／詢價時要收集的資料，缺的 AI 會客氣地請客人補 |
| `handoff_keywords` | 客人說了這些字（真人、殺價、退款…）就不讓 AI 回，改通知你 |
| `quiet_minutes` | 轉真人後 AI 對這個人安靜幾分鐘（預設 30） |
| `reply_guard` | AI 回覆提到金額、匯款、連結、保證打折時改成擬稿 |

群組、社群一律不回。你正在使用 LINE 時，程式不會插手。

## 各行各業通用（v1.3.0 起）

③ 選「行業範本」按「🏷️ 套用」，一鍵帶入 AI 人設、要收集的資料、轉真人回覆。內建：通用、到府服務（冷氣／水電／清潔／搬家）、美業、餐飲、補習課程、買賣網拍、業務。和手機版同一套。

## 與手機同步、Google 雲端備份

- ⑨ 按「☁️ 備份到 Google 雲端」：存到 Google 雲端硬碟的「LINE AI 回覆 / LINE-AI-設定.json」（需要安裝 Google 雲端硬碟電腦版）
- 手機版「LINE AI 回覆」v1.9.0 起，⑨ 可以「存成檔案」「從檔案匯入」，選 Google 雲端硬碟裡的同一個檔案，人設、關鍵字回覆、轉真人、不回名單等設定兩邊通用
- 可勾選「每次儲存設定時，自動備份到 Google 雲端」
- 備份檔不含 Gemini Key
- **手機版和電腦版不要同時開著自動回覆**，同一則訊息可能會被回兩次

## 安全與限制

- 這是模擬人操作官方 LINE 電腦版，不破解 LINE 協定、不需要登入資訊
- 個人帳號自動回覆仍屬使用條款灰色地帶，**建議用擬稿模式**
- 打開聊天室時 LINE 會把訊息標成已讀
- LINE 電腦版改版可能讓程式讀不到畫面，遇到問題請回報


## v1.5.0：決策分流、客人資料、歡迎語／外出模式、避免和手機重複回

- 🧭 決策模型分流（Gemini Decision 2）：跟手機版一樣，急件馬上響鈴＋優先處理，閒聊／廣告不送 AI；失敗或逾時 2 秒改用原本流程。要填 Gemini Key、選付費層或免費層；用本地模型時預設停用（可勾選仍要分流）。有「跑 30 則驗收測試」。
- 參考客人資料：手機版把「🔗 連接其他 App」（冷氣師傅助手）的客人摘要同步到你的 Google 雲端，電腦版每 5 分鐘下載一次，擬稿時參考。
- 👋 新朋友歡迎語、🚗 外出模式（在 ③）。第一次開始監看時，現有的聊天室都不算新朋友。
- 避免重複回：電腦版監看中會每 3 分鐘告訴手機版（同一個 Google 帳號）；電腦版是全自動時，手機版自動改成只擬稿。按「停止監看」或找不到 LINE 時會通知手機恢復。

## v1.4.0：用 Google 帳號登入，和手機自動同步

⑨ 按「🔑 用 Google 帳號登入」，瀏覽器登入時勾選「雲端硬碟中的設定資料」。之後開啟時下載、儲存時上傳、監看中每 5 分鐘檢查一次雲端。手機版 v1.12.0 登入同一個帳號就共用同一份設定。只用 `drive.appdata` 權限，Gemini Key 不上傳。登入授權用 Windows 帳號加密存在 `gdrive.json`。

給自行編譯的人：Google 用戶端 ID 不在原始碼裡，正式版由 GitHub Actions 從 Secrets（`GOOGLE_CLIENT_ID`、`GOOGLE_CLIENT_SECRET`）產生 `gdrive_client.ps1`。

## ☕ 支持開發・回報問題

本工具永久免費、不鎖功能。大部分改進來自網友回報；覺得好用的話，歡迎請開發者喝杯咖啡。

- ☕ [支持開發（贊助）](https://steve19860004.github.io/timeline-macrodroid-guide/support.html?app=linepc)
- 🐞 [回報 bug](https://github.com/steve19860004/line-pc-reply/issues/new)
- 💡 [提功能建議](https://github.com/steve19860004/line-pc-reply/issues/new)

授權：GPLv3
