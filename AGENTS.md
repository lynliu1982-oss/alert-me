# Alert Me 项目规则

## 同一套 HTML 和 GitHub Pages 测试入口

- App 主界面的源文件是本仓库的 `提醒首页-demo.html`。修改前，查看当前工作分支、原有逻辑和上一次可用版本。以现有 HTML 为基础做增量修改。
- Web 测试使用 [原 GitHub Pages](https://lynliu1982-oss.github.io/shiji-web-demo/)。对应仓库是 `lynliu1982-oss/shiji-web-demo`，发布入口为 `main` 分支的 `index.html`。以 App 的 HTML 为基础同步，同时保留浏览器的实时语音转写、已有提醒的本地存储和 GitHub Pages 路由。
- 用户要求 HTML 或网页确认时，把改动发布到原 GitHub Pages。等待 Pages 部署成功，在实际 URL 点击本次改动及受影响的原有功能，再把验证过的链接发给用户。沿用 `?v=<短提交号>` 标明本次版本。
- 订阅进入 GitHub Pages 的 `./onboarding/#paywall`。开发者菜单的重走引导进入 `./onboarding/`。iOS 继续使用应用内对应页面。
- 引导页各语言共用原版视频和结尾画面。引导文字的翻译以底部字幕显示，付费墙界面文案也跟随系统语言。
- 界面改动应保留已验收的提醒和待办、手动添加、筛选与拖动标签、周期、语音输入、设置、主题、引导和订阅入口。核对旧版的真实点击行为、现有数据和后端接口。避免用独立样板、提示文字或模拟权限替换这些入口。
- 区分浏览器和 iPhone 的实测结果。WeatherKit、系统日历与闹钟、原生语音及购买由 iPhone 测试包验证。浏览器无法提供的原生能力要在界面或交付说明中明确。
- Alert Me 的 iOS 闹钟默认使用 15 秒「暖木琴」，已有未响的闹钟会在升级后打开 App 并同步时更新铃声。
- 同一件事的多次提醒合用一张可展开的叠放卡片，展开后可分别修改时间和闹钟。不同事项各自显示，即使来自同一句话。
- 只有带时间、仍在待提醒列表中的项目同步至系统日历。待办不创建日历事件。完成或删除时清理对应日历事件和闹钟，恢复时保留原闹钟选择并重新同步。恢复一律保留原日期和时间。已过期的一次性提醒留在已完成，可取消勾选后编辑，改为未来时间后才回到全部和待提醒并重新排程。已完成列表支持右滑删除，只删除该操作所涉及的记录。
- 删除提醒时，同步删除 Alert Me 为这条提醒创建的系统日历事件及重复实例、系统闹钟和待触发通知。按提醒标识匹配关联项，清理失败时保留记录以便重试。

## iOS 发布与交接

- 使用 GitHub Actions 云端编译、签名和上传。用户要求先确认网页时，完成网页验收后再推进本次 TestFlight 发布。
- 报告 TestFlight 完成前，确认 App Store Connect 处理成功，并核对用户指定的测试组名称、构建号及可测试状态。用户说「测试组」并指向「测试」时，分发到已有的外部组「测试」。用户明确要求内测时，分发到 Alert Me Internal。外部测试需按 TestFlight 流程提交 Beta 审核并核对外部测试状态。提供版本、构建号和对应运行链接，注明仍待真机验证的事项。
- 完成一轮改动时，记录实际修改的分支和提交、可用测试链接、验证过的流程以及待测事项。将用户新确认且会反复使用的项目规则补到本文件。

## 发布记录

### 2026-12-06 云端签名首通 + 显示名修正
- 分支：codex/alert-me-weather-testflight；提交：00ac324（云端签名流程）→ 8757531（显示名 elert me → Alert Me，改 Info.plist + capacitor.config.json）。
- 构建 47608429051（00ac324），2026-12-06 12:31 上传，VALID，已进外部组「测试」；beta 审核 WAITING_FOR_REVIEW，批后外部测试者可见。旧构建 47598085417 仍可装。
- App Store Connect 记录名仍为 elert me，接口改不了，须在网页后台 App Information 里改。
- 待真机验证：80d2354 的改动（只同步带提醒时间的活跃提醒、闹钟图标）、WeatherKit 真机表现。

### 2026-12-06 折叠卡点空白收起 + 系统闹钟实时反馈
- 分支：codex/alert-me-weather-testflight；提交：84c5849（两处：①展开的折叠卡点卡片外空白处自动收起，卡片内和弹窗内点按不收；②notifications.js 的 sync 结果新增 alarmByItem/alarmCount，页面每条提醒/每个折叠成员在闹钟开关旁显示「已设/未设/同步中…」，折叠卡头部显示「已设 x/y」，状态行在全部设好时显示「系统闹钟已设 N 个」）。
- 构建 47611379999（84c5849），2026-12-06 13:08 上传，VALID，已进外部组「测试」；beta 审核 WAITING_FOR_REVIEW，批后外部测试者可见。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47611379999（1 分 55 秒全绿）。上一轮构建 47610528213（2324371，折叠提醒新时间继承闹钟开关）仍在组里可装。
- 待真机验证：①展开的折叠卡点空白处自动收起；②设好闹钟后每条提醒旁立即显示「已设」，不开闹钟的不显示；③折叠卡头部显示「已设 x/y」；④状态行显示「系统闹钟已设 N 个」；⑤上轮修复：给已开闹钟的提醒新加时间，新时间跟着响。

### 2026-12-06 中文开发者页和系统闹钟记录
- 分支：codex/alert-me-weather-testflight。App 提交 2f7d8d9（连点七次打开的中文开发者页及 iOS 闹钟添加记录）、22a8d81（待办操作缩短为 Remind，宽度 48 像素）。
- 发布提交 2be13e0，版本 v20261206-1349（构建 47614881514）。上传成功，App Store Connect 处理状态 VALID。2026-12-06 14:00 已加入外部组「测试」，Beta 提交后 Apple 返回 IN_BETA_TESTING。分发运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47615712883 。复用既有发布证书与 Alert Me CI Distribution 描述文件，已核对证书指纹与构建 47611379999 一致。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47614881514
- 网页预览：https://lynliu1982-oss.github.io/shiji-web-demo/?v=9b59917 。已验证中文开发者页、七次点按和待办按钮宽度。系统闹钟添加记录及响铃仍待 iPhone 真机验证。

### 2026-12-06 Remind Me 更名与外测
- 分支 codex/alert-me-weather-testflight，发布提交 f9b20a6。iPhone 主屏幕、App 首页和网页显示名改为 Remind Me。App Store Connect 应用记录仍使用既有标识。
- 版本 v20261206-1748，构建 47635088653。已上传并加入现有外部测试组「测试」，App Store Connect 于北京时间 17:52 确认 IN_BETA_TESTING。
- 外测链接：https://testflight.apple.com/join/Rq2Qu61T
- 发布运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47635088653
- 网页提交 bf4fc62。提醒卡片显示下一次实际提醒时间，三组重复提醒案例与浏览器回归通过。待验证真机安装后的显示名与提醒记录。

### 2026-12-06 公开仓库后重跑发布（构建 47651437368）
- 分支：codex/alert-me-weather-testflight；构建实际跑在远程最新提交 9c34774（含另一会话的改动：星期放时间下面、卡片加宽、蓝色主题），另含折叠卡点空白收起 + 系统闹钟实时反馈（与构建 47611379999 同源）。
- 构建 47651437368，2026-12-06 20:54 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，外部测试者可直接安装，无需等待。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47651437368（release 4 分 08 秒 + verify-processing 2 分 12 秒，全绿）。仓库 20:23 已改为公开，本轮走公开仓库免费额度。注：运行日志有一条 Node.js 20 弃用提示（actions 被强制跑在 Node 24 上），不影响构建。
- 待真机验证：折叠卡空白收起、每条提醒旁「已设」即时显示、折叠卡头部「已设 x/y」、状态行「系统闹钟已设 N 个」、已开闹钟提醒新加时间跟着响；另验证星期位置、加宽卡片、蓝色主题。

### 2026-12-06 日历事件带提醒（构建 47655974129）
- 分支：codex/alert-me-weather-testflight；提交：5929531（仅改 ios/App/App/ShijiAlarmsPlugin.swift：同步到系统日历的事件加上 EKAlarm(relativeOffset: 0)，在提醒时间响；未变事件判定也要求该提醒在位，旧构建写过的无提醒事件下次同步时补上提醒）。运行 head SHA 已核对与 5929531 一致。
- 构建 47655974129，2026-12-06 21:40 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，外部测试者可直接安装，无需等待。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47655974129（release + verify-processing 全绿，约 6 分钟）。仓库已公开，本轮走公开仓库免费额度。
- 待真机验证：打开 App 让它同步一次，再到系统日历里打开同步过去的事件，核对提醒显示「开始时」且到提醒时间会响；旧版同步过的事件在下次同步后也要补上提醒。提醒只在 App 下次日历同步后出现，打开 App 即触发同步。

### 2026-12-06 权限提示加粗可点设置（构建 47659922036）
- 分支：codex/alert-me-weather-testflight；提交：b359c66（通知与闹钟的权限提示改成「无法正常提醒，请在系统设置中允许 RemindMe …」，底色明显突出，点按跳到系统设置；天气/定位提示不动）。
- 构建 47659922036，2026-12-06 22:21 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，外部测试者可直接安装，无需等待。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47659922036（release + verify-processing 全绿）。仓库已公开，本轮走公开仓库免费额度。
- 待真机验证：拒掉通知权限后，顶部状态行显示底色明显的「无法正常提醒，请在系统设置中允许 RemindMe 通知」，点按跳到系统设置；闹钟权限提示同样措辞与底色；天气/定位提示保持原样不突出。
- 更正：84c5849 记录里写的每条提醒旁「已设/未设」标签已于 2026-12-06 14:22 被提交 242c868（Keep alarm toggles steady without inline success badges）拿掉，当前版本里没有该标签；84c5849 与 47651437368 两节记录中关于「已设」即时显示、「已设 x/y」、状态行「系统闹钟已设 N 个」的待验证项已过时，以本轮的顶部状态行提示为准。notifications.js 仍算 alarmByItem，但页面不再渲染。

### 2026-12-06 新建提醒默认加到日历（构建 47660608917）
- 分支：codex/alert-me-weather-testflight；提交：65b0fa2（新建/编辑提醒的编辑器新增「Add to Calendar」开关，默认开启；只有开了的提醒才同步到系统日历，关掉后下次同步时删除已同步的事件；旧提醒（无此标记）继续同步；待办永不同步；分组编辑不改各成员的开关）。运行 head SHA 已核对与 65b0fa2 一致，本轮同时包含上一提交 b359c66（权限提示加粗可点设置）。
- 构建 47660608917，2026-12-06 22:27 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，外部测试者可直接安装，无需等待。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47660608917（release 2 分 55 秒 + verify-processing 1 分 39 秒，全绿）。仓库已公开，本轮走公开仓库免费额度。注：运行日志有一条 Node.js 20 弃用提示（actions 被强制跑在 Node 24 上），不影响构建；另有 iOS 26.5 SDK 警告 90725（2027 年 4 月起须用 iOS 27 SDK），目前不影响上传。
- 待真机验证：新建提醒时编辑器里有「Add to Calendar」开关且默认开启；关掉开关保存后，下次同步时系统日历里对应的事件被删掉；旧提醒仍正常同步；待办编辑器里没有这个开关。

### 2026-12-06 设置里新建提醒默认加日历（构建 47661801791）
- 分支：codex/alert-me-weather-testflight；提交：85a4777（设置 → 新建提醒新增「Add to Calendar by default」开关，挨着「默认添加至闹钟」，默认开启，存 localStorage 键 alterme-calendar-default；新建提醒（编辑器新建与语音/文字新建）跟随该默认值，编辑器里新建提醒的开关初始状态取该默认值，编辑已有提醒时保持已存值；已有提醒不受影响）。运行 head SHA 已核对与 85a4777 一致。
- 构建 47661801791，2026-12-06 22:40 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，外部测试者可直接安装，无需等待。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47661801791（release 3 分 42 秒 + verify-processing 1 分 41 秒，全绿）。仓库已公开，本轮走公开仓库免费额度。注：运行日志有一条 Node.js 20 弃用提示（actions 被强制跑在 Node 24 上），不影响构建。
- 待真机验证：设置 → 新建提醒里「默认添加到日历」默认开启，挨着「默认添加至闹钟」；关掉后新建提醒不再同步到日历；新建提醒时编辑器的日历开关初始状态跟随该设置默认值。注意：本构建不含此后提交 f0eafed（日历权限提示统一）与 5c5bc38（日历同步总开关），那两项在下一构建。

### 2026-12-06 权限提示加 ❌ 关闭按钮（构建 47662730617）
- 分支：codex/alert-me-weather-testflight；提交：987ff23（通知与日历两条状态行各加一个 ❌ 关闭按钮，点按隐藏该行；下次新建提醒时若权限仍未开，提示重新出现；点按提示文字本身仍跳到系统设置/走原有设置流程）。运行 head SHA 已核对与 987ff23 一致。本轮同时包含之前未进任何已发构建的两提交：f0eafed（日历权限提示文案与通知统一为「无法正常提醒，请在系统设置中允许 RemindMe 完全访问日历」，底色突出可点）与 5c5bc38（设置新增「日历」一栏的「同步提醒到日历」总开关，默认开启；关掉后全部停止同步并在下次同步时删掉已同步的事件，再打开后重新同步；各条提醒的单独开关与新建提醒默认值在总开关之下继续起作用）。上一轮运行 47662195973（提交 5c5bc38）排队中被取消，以本轮为准。
- 构建 47662730617，2026-12-06 22:48 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，外部测试者可直接安装，无需等待。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47662730617（release 2 分 21 秒 + verify-processing 2 分 9 秒，全绿）。仓库已公开，本轮走公开仓库免费额度。注：运行日志有一条 Node.js 20 弃用提示（actions 被强制跑在 Node 24 上），不影响构建。
- 待真机验证：通知与日历权限提示的文字右边各有一个 ❌；点 ❌ 后该行隐藏；新建一个提醒后，若权限仍未开，提示重新出现；点提示文字本身仍跳到系统设置；设置 → 日历里的「同步提醒到日历」总开关默认开启，关掉后系统日历里已同步的事件在下次同步后被删掉；设置 → 新建提醒里的「默认添加到日历」仍在。

### 2026-12-06 权限提示改到新建时弹框（构建 47665581242）
- 分支：codex/alert-me-weather-testflight；提交：7a40b46（权限提示从页面底部两条状态行移到新建提醒时的弹框：页面底部不再显示通知/日历权限提示；新建提醒（输入框新建与对话框新建）时若通知与日历权限都没允许，弹一个框同时列出两项，未允许哪项写哪项；点「取消」关闭，点「打开设置」跳到 App 设置页；编辑已有提醒与待办不弹框）。运行 head SHA 已核对与 7a40b46 一致。
- 构建 47665581242，2026-12-06 23:17 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，外部测试者可直接安装，无需等待。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47665581242（release 3 分 23 秒 + verify-processing 1 分 54 秒，全绿）。仓库已公开，本轮走公开仓库免费额度。注：运行日志有一条 Node.js 20 弃用提示（actions 被强制跑在 Node 24 上），不影响构建。
- 待真机验证：页面底部不再出现通知/日历权限提示行；通知与日历权限都没允许时新建一个提醒，弹出一个框同时列出通知与日历两项；点「取消」关闭弹框；点「打开设置」跳到 App 设置页；编辑已有提醒不弹框；新建待办不弹框。

### 2026-12-07 日历同步按事件时间过滤（构建 47780916875）
- 分支：codex/alert-me-weather-testflight；提交：5879814（日历同步按事件时间而非提醒时间过滤：当天提醒即使提醒时间已过、只要事件时间还在未来，仍同步到系统日历）。运行 head SHA 已核对与 5879814 一致。
- 构建 47780916875，2026-12-07 16:34 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，外部测试者可直接安装，无需等待。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47780916875（release 3 分 42 秒 + verify-processing 1 分 55 秒，全绿）。仓库已公开，本轮走公开仓库免费额度。注：运行日志有一条 Node.js 20 弃用提示（actions 被强制跑在 Node 24 上），不影响构建。
- 待真机验证：新建一条当天提醒（提醒时间已过、事件时间还在未来），确认事件出现在系统日历里；新建一条次日提醒，确认仍同步；事件时间已过的提醒不同步到日历。

### 2026-12-08 订阅试用与硬付费墙（构建 47986033578）
- 分支：codex/alert-me-weather-testflight；提交：564a303（7 天试用：首次启动起算，localStorage 键 alterme-trial-start；首页角落倒计时徽标「试用还剩 X 天」；到期未订阅全 App 锁定，弹不可关闭的硬付费墙 paywall.html?locked=1，iPhone App 内无叉，只能付费或卸载；StoreKit 2 插件 ShijiSubscriptionPlugin，产品 remindme_annual 年付 29.99 美元、remindme_weekly 周付 0.99 美元，各带 7 天免费试用；开发者页新增「重置试用」「试用到期」两个测试开关）＋ 7c5eb8e（产品 ID 由 annual/weekly 改为 remindme_annual/remindme_weekly：苹果要求同一开发商下产品 ID 全局唯一，annual/weekly 已被 VoiceBrain 占用）＋ 8cb392a（把 ShijiSubscriptionPlugin.swift 补进 Xcode 工程 target：首轮构建 47985683075 在「Build and sign iOS app」失败，报错 ShijiAlarmsPlugin.swift:15:40 cannot find 'ShijiSubscriptionPlugin' in scope，原因是新文件未进 project.pbxproj 的编译列表；补上四处引用后重跑通过）。运行 head SHA 已核对与 8cb392a 一致。
- 构建 47986033578，2026-12-08 12:25 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，外部测试者可直接安装，无需等待。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47986033578（release 2 分 18 秒 + verify-processing 1 分 38 秒，全绿）。仓库已公开，本轮走公开仓库免费额度。注：运行日志有一条 Node.js 20 弃用提示（actions 被强制跑在 Node 24 上），不影响构建。订阅产品组 RemindMe Subscriptions（ID 22677173），年付 Apple ID 6844353352、周付 6844353944，均 READY_TO_SUBMIT；目前只在美国销售（availableTerritories=[USA]），沙盒购买须用美国区沙盒账号，中国区测试者测不了购买（试用倒计时、到期锁墙、开发者开关仍可测）；审核截图目前是示意 mockup，正式提审前须换成真实付费墙截图。
- 待真机验证：首页角落显示「试用还剩 X 天」，订阅后徽标消失；开发者页「试用到期」一点立即弹无叉硬付费墙，「重置试用」恢复完整 7 天；用美国区沙盒账号买年付/周付（7 天免费试用、到期自动扣款）与恢复购买；重装后订阅状态仍认；提醒/待办/日历/闹钟等原有功能不受影响。注意：网页预览版锁定时仍保留叉（附购买提示），否则演示页 7 天后会锁死无法购买，此为有意保留的网页特例，App 内无叉。

### 2026-12-08 付费墙七下开发者入口（构建 47988487643）
- 分支：codex/alert-me-weather-testflight；提交：99a2f0e（仅改 assets/alertme-subscription/paywall.html，+70 行：付费墙顶部品牌行（.offer-brand）连点七下弹出开发者测试面板，点按间隔超过 1200ms 则计数清零，与首页品牌按钮的七下入口同款；面板内有试用状态行（试用开始时间、剩余天数、本地订阅标记）与「重置试用」「试用到期」两个按钮及关闭按钮；「重置试用」清掉本地订阅标记、把试用开始时间置为当前并跳回首页，试用重新算 7 天；「试用到期」把试用开始时间置为 8 天前并留在锁定的付费墙上；锁定、未锁定与网页预览下均可打开，无任何可见按钮或提示）。运行 head SHA 已核对与 99a2f0e 一致。本构建无新 Swift 文件，不需改 Xcode 工程。
- 构建 47988487643，2026-12-08 12:45 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，外部测试者可直接安装，无需等待。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47988487643（release 2 分 22 秒 + verify-processing 2 分 11 秒，全绿）。仓库已公开，本轮走公开仓库免费额度。注：运行日志有一条 Node.js 20 弃用提示（actions 被强制跑在 Node 24 上），不影响构建。本构建不改订阅产品与销售地区（销售地区已另行扩到除中国外 174 个地区，各地区 7 天试用已补齐）。
- 待真机验证：试用到期锁墙后，在付费墙顶部品牌行连点七下弹出开发者面板；点「重置试用」回到 App 首页且倒计时显示 7 天；点「试用到期」后仍锁在无叉付费墙上；未锁定时从付费墙同样能七下打开面板；购买/恢复与提醒/待办/日历/闹钟等原有功能不受影响。

### 2026-12-08 试用倒计时改小灰字（构建 47998240721）
- 分支：codex/alert-me-weather-testflight；提交：8e9899c（仅改 提醒首页-demo.html，2 行 CSS：首页试用倒计时「试用还剩 X 天」从订阅按钮旁的金色药丸改成 11px 小灰字（主题 muted 色、无底色/无药丸），单独一行右对齐放在订阅按钮与设置齿轮上方，不占横向空间；无 JS、文案、翻译改动；已订阅/过期时隐藏，行高随之收起）。运行 head SHA 已核对与 8e9899c 一致。本构建无新 Swift 文件，不需改 Xcode 工程；同时包含上一构建 99a2f0e 的付费墙七下开发者入口。
- 构建 47998240721，2026-12-08 14:00 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，外部测试者可直接安装，无需等待。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/47998240721（release 约 2 分 32 秒 + verify-processing 约 3 分 21 秒，全绿；verify-processing 在等 Apple 处理时较慢）。仓库已公开，本轮走公开仓库免费额度。注：运行日志有一条 Node.js 20 弃用提示（actions 被强制跑在 Node 24 上），不影响构建。本构建不改订阅产品与销售地区（销售地区已另行扩到除中国外 174 个地区，各地区 7 天试用已补齐）。
- 待真机验证：试用期间首页右上角订阅按钮与齿轮上方显示一行 11px 小灰字「试用还剩 X 天」，不挤占订阅按钮与齿轮；订阅后该行消失；付费墙七下开发者入口仍待真机确认（锁定态下在付费墙顶部品牌行连点七下弹出面板，点「重置试用」回 App 且倒计时显示 7 天）。

### 2026-12-08 英文解析修复（构建 48022366135）
- 分支：codex/alert-me-weather-testflight；提交：8851df4（仅改 提醒首页-demo.html，+51/−8：英文输入解析修复。用户报的两个：Take medicine 12:00 and 17:00 现在拆成 12:00 与 17:00 两个同组时间槽（多时间拆分不再要求带「每天」），I get up at 7 every morning 现在解析为每天 07:00 提醒而非待办。顺带扫了一遍其他英文说法并修好：every evening/night 认每天、裸小时 at 7 / at seven / tonight at 8→20:00、every Monday at 9 保住 09:00、on the 25th 认日期、once/twice a day、英文闹钟词 wake me up / set an alarm for / alarm at 设置闹钟标记、don't forget to / remember to 开头语从标题剥掉、every Tuesday and Thursday 展开成两个同组每周提醒。有意未做：on weekdays（数据模型没有周一至周五重复）、一句话里两个不同事件用 and 连接、一句话里两个时段重复短语。注：用户截图里的 Daily 05:00 按标题原文未能复现，代码里没有任何路径把 17:00 卷成 05:00，用户实际输入的原文可能与标题略有出入；可验证的毛病（两个钟点不拆、第二个时间留在标题里）已修，17:00 在所有轨迹里保持 17:00。中文输入回归检查与改前完全一致（Node 抽实际解析函数验证）。运行 head SHA 已核对与 8851df4 一致。本构建无新 Swift 文件，不需改 Xcode 工程。
- 构建 48022366135，2026-12-08 16:47 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，外部测试者可直接安装，无需等待。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/48022366135（release 3 分 11 秒 + verify-processing 3 分 57 秒，全绿）。仓库已公开，本轮走公开仓库免费额度。注：运行日志有一条 Node.js 20 弃用提示（actions 被强制跑在 Node 24 上），不影响构建。本构建不改订阅产品与销售地区，未挂 App Store 版本。
- 待真机验证：英文输入 Take medicine 12:00 and 17:00 拆成 12:00 与 17:00 两个时间槽、标题干净；I get up at 7 every morning 解析为每天 07:00 提醒；其他英文说法（every evening、tonight at 8、wake me up at 7 等）解析正确；中文输入解析与之前一致，提醒/待办/日历/闹钟等原有功能不受影响。

### 2026-12-08 闹钟响铃颜色改金色（构建 48023735403）
- 分支：codex/alert-me-weather-testflight；提交：97af663（仅改 ios/App/App/ShijiAlarmsPlugin.swift，1 行：AlarmKit 展示 tintColor 原写死旧深绿 Color(red: 0.14, green: 0.30, blue: 0.23)（2026-12-02 换图标前的旧图标色），响铃横幅的闹钟图形与文字按此色渲染，所以 App 图标已是金铃铛、响铃却还是绿的；改为图标金色 #F6BA2A（Color(red: 0.965, green: 0.729, blue: 0.165)）。其余未改。注：已排未响的旧闹钟是按旧属性创建的，能否换上新色取决于插件在启动/同步时的重排逻辑，本轮未改同步逻辑。运行 head SHA 已核对与 97af663 一致。本构建无新 Swift 文件，不需改 Xcode 工程。
- 构建 48023735403，2026-12-08 16:57 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，外部测试者可直接安装，无需等待。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/48023735403（release 3 分 1 秒 + verify-processing 3 分 16 秒，全绿）。仓库已公开，本轮走公开仓库免费额度。注：运行日志有一条 Node.js 20 弃用提示（actions 被强制跑在 Node 24 上），不影响构建。本构建不改订阅产品与销售地区，未挂 App Store 版本。
- 待真机验证：新建一条带闹钟的提醒，到点响铃时横幅闹钟图形与文字为金色而非绿色；已排未响的旧闹钟响铃颜色是否随重排更新；提醒/待办/日历/通知等原有功能不受影响。

### 2026-12-08 完全免费版 + 英文双时间折叠再修（构建 48046939070）
- 分支：codex/alert-me-weather-testflight；提交：611b323 + 5a8fcc3。611b323（英文双时间不折叠再修）：规范句走底部输入框改前模拟就能折叠（含 17:40 时段），真机失败未能用原句复现；查实两类分叉并已修——右上 +Add Event 手动编辑器标题从不解析（唯一能解释原始卡片：标题原样 + Daily 05:00 单卡），现新建时标题含双时间拆同组双槽（表单重复/闹钟/日历开关沿用）；变体不折叠全修（逗号+and、&、o'clock 口述、拼写小时、裸小时 12 and 17、分号/换行分隔、同句同名分组键去日期）。5a8fcc3（完全免费，用户 2026-12-08 19:05 决定不收费、纯免费）：删试用门禁/倒计时小灰字/Subscribe 按钮/#subscribe 路由/开发者弹窗订阅测试区，顶栏只剩设置齿轮；引导结束 Continue 改直达首页并写完成标记；paywall.html 整页换成跳回首页的桩（被锁用户更新后直接回 App）；privacy 页改 "Remind Me is free"；subscriptions.js 删除、notifications.js 删其导入；启动清 alterme-trial-start/alterme-subscribed 旧键，提醒/待办/设置数据不动。原生 ShijiSubscriptionPlugin.swift 保留休眠（无 JS 调用方，删它要动 project.pbxproj 四处，零用户可见收益）。自测证据（抽页面真实代码模拟）：全新首启引导直达 App 无徽标无 Subscribe；试用过期 30 天零重定向直进 App；Take medicine 12:00 and 17:00 折叠双槽、手动 Add Event 双时间拆槽、I get up at 7 every morning 为 Daily 07:00、中文四条与此前一致。证据先报用户、用户点头后才上传。运行 head SHA 已核对与 5a8fcc3 一致。本构建无新 Swift 文件，不需改 Xcode 工程。
- 构建 48046939070，2026-12-08 19:13 上传，VALID，已进外部组「测试」；beta 审核已 APPROVED，externalBuildState 为 IN_BETA_TESTING，外部测试者可直接安装。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/48046939070（release 构建/签名/上传成功；verify-processing 的分发步 POST betaGroups relationships/builds 遇 ASC 一致性竞态报 404 NOT_FOUND，构建当时已 VALID，系 Apple 侧资源可见性延迟，非代码问题；随后经 ASC API 手动完成加组 + beta 审核提交并读回核实）。仓库已公开，本轮走公开仓库免费额度。本构建不改订阅产品：remindme_annual/remindme_weekly 保持 READY_TO_SUBMIT、未提交、未挂版本；未改 App Store 版本已挂构建。
- 待真机验证：顶栏只剩设置齿轮的版式正常；引导走完点 Continue 直达 App 不循环；此前被锁墙用户更新后直接进 App 且原有提醒都在；英文双时间（含手动 Add Event 标题）折叠成一张卡；上一构建的闹钟响铃金色仍待确认（新建闹钟响铃为金色、已排未响旧闹钟是否随重排更新）。

### 2026-12-08 表头阳光（构建 48056221892）
- 分支：codex/alert-me-weather-testflight；提交：486062f + ef79526。486062f（表头阳光初版）：首页表头左上角加阳光覆盖层（亮白金光源 + 细光束 + 115° 暖色 wash），只在表头带内、底部渐隐，卡片区无特效；覆盖层 pointer-events:none，铃铛/标题/齿轮在光晕之上。ef79526（按主题给光上色，用户指着批准预览说「这种」并明确粉色主题只有粉和光）：三层光色抽成 --header-sun-* 主题变量；金色（wheat）主题 8 个 rgba 值与 486062f 写死值逐字相同、几何与强度不动；粉/蓝/绿主题换成各自色系的近白光（粉白/蓝白/绿白），光束结构与强度不变、仍清晰可见，不再带金色。表头底色未改，无 JS 改动。自测证据：PIL 按 CSS 精确数值模拟渲染四主题 + 金主题改前对比（~/workspace/alert-me-sun-evidence.png），金色暖阳、粉色只有粉与粉白光束、蓝/绿同理，阳光均只在表头带；CSS/DOM 审计全过（金色 rgba 与 486062f 一致、粉/蓝/绿无金色 rgba 可达、几何规则除颜色外不变、覆盖层唯一且 aria-hidden/pointer-events:none、品牌与齿轮 id 未动、表头底色未改）；内联脚本与 notifications.js/alarms.js 语法全过；解析回归全过（Take medicine 12:00 and 17:00 折叠双槽、逗号+and、o'clock 每日双槽、I get up at 7 every morning 为 Daily 07:00、每天12点和17点吃药折叠、每天早上7点起床、明天上午9点开会、买牛奶待办）。用户 2026-12-08 晚说「你直接上传吧」，自测通过后直接发布、未等证据确认。运行 head SHA 已核对与 ef79526 一致。本构建无新 Swift 文件，不需改 Xcode 工程。
- 构建 48056221892，2026-12-08 20:29 上传，VALID，已进外部组「测试」（组 ID 6fbd9c72-5f76-4a05-bdb5-5da331ba0780，读回确认成员关系，组内共 30 个构建）；beta 审核已 APPROVED，externalBuildState 为 IN_BETA_TESTING，外部测试者可直接安装。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/48056221892（release 20 分 48 秒 + verify-processing 3 分 29 秒，全绿；本轮 altool 上传耗时约 19 分钟，分发步一次成功、无需手动加组）。仓库已公开，本轮走公开仓库免费额度。本构建不改订阅产品：remindme_annual/remindme_weekly 保持 READY_TO_SUBMIT、未提交、未挂版本；未改 App Store 版本已挂构建。
- 待真机验证：金色主题表头阳光与批准预览一致（左上角光源 + 光束、只在表头、卡片区干净）；切粉色主题只有粉与粉白光束、无金色且光束看得见，蓝/绿主题同理；阳光贴到状态栏最顶边；品牌七下入口与设置齿轮点按不受影响；上一构建待验项（顶栏只剩齿轮、引导 Continue 直达、被锁用户更新后直进 App、英文双时间折叠、闹钟响铃金色）仍待确认。

### 2026-12-08 五种语言拆词（构建 48081625664）
- 分支：codex/alert-me-weather-testflight；提交：e94d8d7（仅改 提醒首页-demo.html，+725/−5：新增 localizedSchedule()，内含西班牙语/法语/德语/日语/葡萄牙语五个独立解析函数，每种语言一套完整规则集逐语言写明——时间标记（a las 3 / à 15h / um 15 Uhr / 15時30分 / às 15h）、多时间连接词拆双槽折叠（y / et / und / と / e）、今天/明天/星期/明确日期、周期（todos los días / tous les jours / jeden Tag / 毎日 / todos os dias 等）、时段默认、闹钟词（despiértame / réveille-moi / weck mich / 起こして / me acorde）设紧急标记、框架词剥除（recuérdame / rappelle-moi / erinnere mich / リマインドして / lembre-me）、拼写数字（含汉字数字）。归一化目标与英文层一致，事件词保留原文作标题；语言靠特征词打分识别且须压过英文标记分才启用，中英文输入不走这层；输入框/多时间/星期展开三个入口都接上，手动 Add Event 标题路径同样生效。界面此前已有 7 种语言翻译但拆词只有中英文，用户 2026-12-08 晚指出后补齐。未覆盖（与英文局限一致）：一句话两个不同事件不拆、工作日重复（数据模型无周一至周五重复）、混合语言只按得分最高的一种拆。自测证据：抽页面真实解析函数 Node harness，固定 2026-12-08 周二 16:36 + 21:00 晚间组，105 句全过（每种 20 句 + 晚间 5 句），另 23 个边界用例全过（提前提醒、不用闹钟、每月/每年、两次/天、拼写多时间、纯待办不误判），手动 Add Event 标题五种语言双时间全折叠；中英回归 28 条控制句 × 2 时段与改前逐条比对 56 条完全一致、0 差异；整页内联脚本 + notifications.js/alarms.js 语法全过。证据先报用户、用户点头后才上传。运行 head SHA 已核对与 e94d8d7 一致。本构建无新 Swift 文件，不需改 Xcode 工程。
- 构建 48081625664，2026-12-08 22:34 上传，VALID，已进外部组「测试」（组 ID 6fbd9c72-5f76-4a05-bdb5-5da331ba0780，读回确认成员关系，组内共 31 个构建）；beta 审核已 APPROVED，externalBuildState 为 IN_BETA_TESTING，外部测试者可直接安装。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/48081625664（release 3 分 16 秒成功；verify-processing 分发步 POST betaGroups relationships/builds 遇 ASC 一致性竞态报 404 NOT_FOUND，与构建 48046939070 同因，构建当时已 VALID；随后经 ASC API 手动补齐 whatsNew 本地化 + beta 审核提交，加组重试约 12 分钟后成功并读回核实 IN_BETA_TESTING）。仓库已公开，本轮走公开仓库免费额度。本构建不改订阅产品：remindme_annual/remindme_weekly 保持 READY_TO_SUBMIT、未提交、未挂版本；App Store 版本换包重提由上线会话负责，本轮未动。
- 待真机验证：五种语言各说一句建提醒（语音转写原文的实际说法），如西语 Recuérdame tomar la medicina a las 12:00 y a las 17:00 todos los días 折叠双槽、法语 à 12h et 17h、德语 um 12 und 17 Uhr、日语 毎日12時と17時、葡语 às 12h e às 17h；设置语言切到对应语言后界面与识别配合正常；中英文识别与之前一致；上一构建待验项（表头阳光四主题、顶栏只剩齿轮、引导 Continue 直达、被锁用户更新后直进 App、英文双时间折叠、闹钟响铃金色）仍待确认。

### 2026-12-10 WeatherKit 法律归属链接可点（构建 48539016061）
- 分支：codex/alert-me-weather-testflight；提交：93641b4（改 提醒首页-demo.html + ios/App/App/ShijiWeatherPlugin.swift，+34/−3）。背景：App Store 审核 2026-12-10 15:53 以 Guideline 5.2.5 驳回——表头有温度与 Weather 归属但缺法律来源链接。核查上一构建 48081625664（e94d8d7）：归属 <a id="weather-credit"> 标记里无 href、靠 JS 在天气加载后赋 legalPageURL，点按区只有 12px 高图片（min-height 28px）、无可点提示，且 target="_blank" 在 Capacitor 原生壳里无外部打开处理，审核员找不到可用的法律链接。修复：①标记里写死 href="https://weatherkit.apple.com/legal-attribution.html" + aria-label；②点按区扩到 min-height 36px（padding 10px 8px + 负 margin 抵消，版式不移）；③点按改走原生插件新方法 openLegalAttribution（UIApplication.shared.open 打开法律页，网页端回退 window.open）；④设置 → Weather 一栏加常驻「Apple Weather Legal Attribution」链接（同 URL、同打开方式，六种非英文语言翻译齐全）。天气显示与归属保留不动；表头阳光覆盖层 pointer-events:none 且天气行在表头带下方，不挡点按；品牌七下入口与齿轮未动。无新 Swift 文件，不需改 Xcode 工程。自测证据：DOM/CSS 审计（两处链接 URL 精确、点按区 36px、z 序与 pointer-events 无阻挡、版式未移）；整页内联脚本 + notifications.js/alarms.js 语法全过；解析回归抽查全过（Take medicine 12:00 and 17:00 折叠双槽、每天12点和17点吃药折叠、西语 Recuérdame…a las 12:00 y a las 17:00 todos los días 折叠、I get up at 7 every morning 为 Daily 07:00）。上线会话交代修完直接上传报构建号，自测通过后发布。运行 head SHA 已核对与 93641b4 一致。
- 构建 48539016061，2026-12-10 20:05 上传，VALID，已进外部组「测试」（组 ID 6fbd9c72-5f76-4a05-bdb5-5da331ba0780，读回确认成员关系，组内共 32 个构建）；beta 审核已 APPROVED，externalBuildState 为 IN_BETA_TESTING，外部测试者可直接安装。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/48539016061（release + verify-processing 全绿；排队等 macOS runner 约 10 分钟）。仓库已公开，本轮走公开仓库免费额度。本构建不改订阅产品；App Store 版本换包重提与审核备注由上线会话负责，本轮未动。
- 待真机验证：更新到这一版，点温度旁的 Weather 归属，跳到 Safari 打开 weatherkit.apple.com/legal-attribution.html；设置 → Weather 里的「Apple Weather Legal Attribution」链接同样能打开；用户录屏展示点开链接过程，供上线会话随重提附上。

### 2026-12-11 定位预提示删除（Guideline 5.1.1(iv)，构建 48796225241）
- 分支：codex/alert-me-weather-testflight；提交：5efbd23（改 提醒首页-demo.html + ios/App/App/Info.plist，+44/−62）。背景：App Store 审核 2026-12-11 21:01 以 Guideline 5.1.1(iv) 驳回——开天气前 App 先弹自制的「Location Required」对话框（「Location access is off, so Remind Me can’t get your local weather.」+「Enable Location」按钮），苹果认为这是在引导用户允许定位，且关闭选项的措辞说明 App 明知不授权也能工作。修复：①删 `<dialog id="weather-permission">` 整段及全部 JS 引用；②开「Show weather next to date」开关直通系统定位权限请求（已拒过则直接打开系统设置），中间不再有任何自制对话框；③天气开关新装默认关闭（wantsWeather 由 `!== "off"` 改为 `=== "on"`，无键即关；此前未动过开关的老用户更新后天气为关，需手动再开）；④表头天气按钮只在从未问过权限时出现，文案由「Enable Location」改为「Show Weather」，拒过权限后不再显示（从设置开关重开）；⑤设置 → Weather 一栏与 Info.plist 的 NSLocationWhenInUseUsageDescription 同步改写：定位是可选的、仅用于显示当地天气，不开定位提醒功能完全不受影响（六种非英文语言翻译齐全）；⑥全仓库扫查「Location Required」「Enable Location」「weather-permission」及「没定位就没天气」类文案已清零，原生 ShijiWeatherPlugin.swift 本就直接调 requestWhenInUseAuthorization、无预提示，未动。无新 Swift 文件，不需改 Xcode 工程。本构建**不含**待定的闹钟变金修复：本地提交 d3d06ce（alarms.js 版本标记升代、老闹钟重排变金）因用户说「先这样吧」暂缓，分支 `tint-fix-pending` 保留该提交未删；本轮在 b290f3e 上另开分支 `codex/alert-me-location-fix` 做改动，alarms.js 与 b290f3e 的 diff 为 0，确认未带入。自测证据：抽页面真实解析函数 Node harness 10 项全过（Take medicine 12:00 and 17:00 折叠双槽、每天12点和17点吃药折叠、draftTasks 与改前行为一致；无预提示对话框、开关默认关、开开关直通系统请求、提示文案七处、plist 措辞、「Show Weather」七处、alarms.js 未动）；整页内联脚本 + notifications.js/alarms.js 语法全过。上线会话交代修完直接上传报构建号，自测通过后发布。运行 head SHA 已核对与 5efbd23 一致。
- 构建 48796225241，2026-12-11 22:01 上传（北京时间；运行 https://github.com/lynliu1982-oss/alert-me/actions/runs/48796225241：release 成功，verify-processing 分发步 POST betaGroups relationships/builds 遇 ASC 一致性竞态 404 NOT_FOUND，与构建 48046939070/48081625664 同因；随后经 ASC API 手动加组 + beta 审核提交，404 持续约 18 分钟、重试 7 次后成功），VALID，已进外部组「测试」（组 ID 6fbd9c72-5f76-4a05-bdb5-5da331ba0780，读回确认成员关系）；beta 审核已 APPROVED，externalBuildState 为 IN_BETA_TESTING，外部测试者可直接安装。仓库已公开，本轮走公开仓库免费额度。本构建不改订阅产品；App Store 版本换包重提由上线会话负责，本轮未动。
- 待真机验证：全新安装（或清掉 alterme-weather-visible-v1）后天气开关默认关闭、提醒正常工作；设置里打开天气开关，系统定位权限框直接弹出、中间无自制对话框；拒绝后开关保持关闭、无任何提示框；再打开开关直接跳系统设置；允许后日期旁显示当地天气；设置 → Weather 的「定位是可选的」说明行在六种非英文语言下显示正常；上一构建待验项（WeatherKit 法律链接点开、表头阳光四主题、英文双时间折叠、闹钟响铃金色——老闹钟仍绿是已知待定项，见 d3d06ce）仍待确认。

### 2026-12-14 主屏幕显示名改 Reminder + 版本升 1.0.1（构建 49257904937）
- 分支：codex/alert-me-weather-testflight；提交：8d96fdb（主屏幕显示名 Remind Me → Reminder，用户 2026-12-14 在上线会话决定：改 ios/App/App/Info.plist 的 CFBundleDisplayName、capacitor.config.json 的 appName、CI workflow 里 CFBundleDisplayName 断言与摘要行；代码里旧值是「Remind Me」，不是旧记的「时记」，仓库内无 InfoPlist.strings、无 INFOPLIST_KEY_CFBundleDisplayName；App 内品牌「Remind Me」、bundle ID、权限文案与全部功能未动）+ 27fe430（MARKETING_VERSION 1.0 → 1.0.1，project.pbxproj 两处）。背景：1.0 已过审、pre-release train 已关闭，8d96fdb 的首轮构建 49257169926 上传被拒（90062 版本号须高于已批准的 1.0 + 90186 train 关闭）；上线会话已在 ASC 建好 1.0.1（名字/副标题/关键词已填），二进制版本号须为 1.0.1 才能上传。另：改 workflow 文件触发了 push 自动构建 49257165683（与手动派发同提交），已取消，只留手动派发一条。本构建**不含**待定的闹钟变金修复 d3d06ce（仍在本地分支 `tint-fix-pending`，用户说先这样）：alarms.js 与发布头 0082796 的 diff 为 0。自测证据：grep 确认 CFBundleDisplayName/appName/CI 断言三处均为 Reminder、仓库内无「时记」；整页内联脚本 + alarms.js/notifications.js 语法全过；解析回归抽查（抽页面真实解析函数，固定 2026-12-14 10:00 北京时间）：Take medicine 12:00 and 17:00 折叠双槽、每天12点和17点吃药折叠双槽每天。运行 head SHA 已核对与 27fe430 一致。
- 构建 49257904937，2026-12-14 17:52 上传（北京时间），VALID，已进外部组「测试」（组 ID 6fbd9c72-5f76-4a05-bdb5-5da331ba0780，读回确认成员关系，组内共 34 个构建）；preReleaseVersion 为 1.0.1。beta 审核已提交（submittedDate 2026-12-14 17:53 北京时间），记录时状态 WAITING_FOR_REVIEW / externalBuildState WAITING_FOR_BETA_REVIEW（新版本 train 首个构建，未像此前同 train 构建那样即时 APPROVED；不影响上线会话把构建挂到 ASC 1.0.1 提交 App Store 审核）。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/49257904937（release + verify-processing 全绿）。仓库已公开，本轮走公开仓库免费额度。本构建不改订阅产品；ASC 1.0.1 挂构建与提交由上线会话负责，本轮未动 App Store 元数据。
- 待真机验证：更新到这一版后，主屏幕图标下显示名读作「Reminder」；App 内品牌仍为 Remind Me；提醒/待办/日历/闹钟/天气等原有功能不受影响；老闹钟仍绿是已知待定项（d3d06ce 未带入）。

### 2026-12-16 版本升 1.0.2 + 二进制语言声明补齐（构建 49704861154）
- 分支：codex/alert-me-weather-testflight；提交：b4ded4d（改 ios/App/App.xcodeproj/project.pbxproj + ios/App/App/Info.plist，+18/−2）。背景：上线会话已在 ASC 建好 1.0.2 并填 8 种语言商店元数据，但现有构建 49257904937 是 1.0.1、挂不上 1.0.2，须出 1.0.2 构建。改动：①MARKETING_VERSION 1.0.1 → 1.0.2（project.pbxproj 两处；Info.plist 的 CFBundleShortVersionString 走 $(MARKETING_VERSION)，仓库内无其他 1.0.1 残留）；②语言声明核查：界面实际支持 7 种语言（en-US、zh-CN、es-ES、fr-FR、de-DE、ja-JP、pt-BR，设置里有语言按钮、翻译与拆词齐全），但二进制此前只声明英文（project.pbxproj knownRegions 只有 en/Base、只有 Base.lproj、Info.plist 无 CFBundleLocalizations），上线会话本地只查到 en/zh 与此有关；现补 CFBundleLocalizations（en、zh-Hans、es、fr、de、ja、pt-BR）+ knownRegions 同步加六种，只声明界面真有的 7 种。商店元数据是 8 种、界面 7 种，差的那一种界面没有对应语言，未虚报声明，待上线会话核对是哪一种。功能与 1.0.1 完全一致，无其他改动。本构建**不含**待定的闹钟变金修复 d3d06ce（仍在本地分支 `tint-fix-pending`，用户说先这样）：alarms.js 与发布头 19d8d76 的 diff 为 0。自测证据：grep 确认 MARKETING_VERSION 两处均为 1.0.2、ios/ 与 .github/ 内无 1.0.1 残留、CFBundleDisplayName 仍为 Reminder、plist 解析正常且 CFBundleLocalizations 七种齐全；整页内联脚本 + alarms.js/notifications.js 语法全过；解析回归抽查（抽页面真实解析函数，固定 2026-12-16 10:00 北京时间）：Take medicine 12:00 and 17:00 折叠双槽、每天12点和17点吃药折叠双槽每天。运行 head SHA 已核对与 b4ded4d 一致。无新 Swift 文件，不需改 Xcode 工程结构（仅 knownRegions 列表）。
- 构建 49704861154，2026-12-16 10:53 上传（北京时间），VALID，preReleaseVersion 为 1.0.2，已进外部组「测试」（组 ID 6fbd9c72-5f76-4a05-bdb5-5da331ba0780，组侧读回确认成员关系，组内共 35 个构建）；beta 审核已提交（submittedDate 2026-12-16 10:54 北京时间），记录时状态 WAITING_FOR_REVIEW / externalBuildState WAITING_FOR_BETA_REVIEW（新版本 train 首个构建；不影响上线会话把构建挂到 ASC 1.0.2 提交 App Store 审核）。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/49704861154（release + verify-processing 全绿，分发步一次成功、无需手动加组）。仓库已公开，本轮走公开仓库免费额度。本构建不改订阅产品；ASC 1.0.2 挂构建与提交由上线会话负责，本轮未动 App Store 元数据。
- 待真机验证：更新到这一版后版本号显示 1.0.2、主屏幕显示名仍为 Reminder；系统设置 → Reminder → 语言里能看到 7 种语言可选（此前只有英文）；提醒/待办/日历/闹钟/天气等原有功能不受影响；老闹钟仍绿是已知待定项（d3d06ce 未带入）。

### 2026-12-16 App 内品牌 Remind Me 全面改 Reminder（构建 49709662464）
- 分支：codex/alert-me-weather-testflight；提交：a46403e（改 9 文件，+53/−53）。背景：用户 2026-12-16 令软件里所有 Remind Me/RemindMe 改为 Reminder；1.0.2 商店提交等这一构建，上一构建 49704861154 不再使用，版本号保持 1.0.2。全仓扫查（Remind Me/RemindMe/remindme/时记，大小写不敏感）后分类改名，用户可见共改 72 处：提醒首页-demo.html 47 处（页面标题与六种语言标题译文、表头品牌按钮、权限对话框与状态行文案、七种语言权限译文的键与值同步改——英文键本身即英文界面文案，键与调用点一并改；含此前西/法/德/日/葡译文里残留的 AlertMe 与闹钟权限文案里的 AlertMe）、privacy.html 10 处、paywall.html 2 处、Info.plist 五条权限用途说明 5 处、引导页 part-00/part-07 3 处（标题/aria/字标）+ build-web.mjs 构建替换目标改 Reminder（构建产物引导页标题与字标均为 Reminder）、Android strings.xml 应用名 时记→Reminder 2 处、ShijiSubscriptionPlugin.swift 注释 1 处。故意保留未改（非用户可见标识）：localStorage 键 alterme-*（改了清用户数据）、bundle ID com.lennywang1331.elertme、StoreKit 产品 ID remindme_annual/remindme_weekly、AlterMeDisplayVersion 键、文件名与代码标识符、CI workflow 显示名（改 workflow 文件会触发 push 自动构建）、解析器正则里的英文框架词 remind me（功能词，非品牌）、AGENTS.md 历史记录（不改写旧条目）。主屏幕显示名与 capacitor appName 此前已是 Reminder，未动。本构建**不含**待定的闹钟变金修复 d3d06ce（仍在本地分支 `tint-fix-pending`，用户说先这样）：alarms.js 与发布头 a4ab5ae 的 diff 为 0。自测证据：改后全仓 grep 用户可见 Remind Me/RemindMe/时记 清零，残留仅上述标识类（workflow 名、产品 ID、解析正则、历史记录）；引导页按 build-web 逻辑模拟组装，标题 Reminder · Onboarding、字标 Reminder、旧品牌 0 命中；整页内联脚本 + alarms.js/notifications.js 语法全过；解析回归抽查（抽页面真实解析函数，固定 2026-12-16 11:30 北京时间）：Take medicine 12:00 and 17:00 折叠双槽、每天12点和17点吃药折叠双槽每天、西语 Recuérdame…a las 12:00 y a las 17:00 todos los días 折叠双槽每天；MARKETING_VERSION 两处均为 1.0.2、CFBundleDisplayName 为 Reminder、CFBundleLocalizations 七种齐全。运行 head SHA 已核对与 a46403e 一致。无新 Swift 文件，不需改 Xcode 工程。
- 构建 49709662464，2026-12-16 11:27 上传（北京时间），VALID，preReleaseVersion 为 1.0.2，已进外部组「测试」（组 ID 6fbd9c72-5f76-4a05-bdb5-5da331ba0780，组侧读回确认成员关系，组内共 36 个构建）。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/49709662464（release 成功；verify-processing 分发步已确认加组，但在提交 beta 审核时遇 422 ANOTHER_BUILD_IN_REVIEW——同 train 上一构建 49704861154 的 beta 审核尚未完成，苹果不许同 train 两构建同时在 beta 审核；本构建 externalBuildState 为 READY_FOR_BETA_SUBMISSION、internalBuildState 为 READY_FOR_BETA_TESTING，beta 审核待上一构建出结果后可再提交，不影响上线会话把构建挂到 ASC 1.0.2 提交 App Store 审核）。仓库已公开，本轮走公开仓库免费额度。本构建不改订阅产品；ASC 1.0.2 挂构建与提交由上线会话负责，本轮未动 App Store 元数据。
- 待真机验证：更新到这一版后表头品牌、页面标题、设置与权限对话框文案均读作 Reminder，中文权限文案为「请在系统设置中允许 Reminder …」；引导页字标为 Reminder；系统权限弹窗（定位/麦克风/闹钟/日历）文案以 Reminder 开头；提醒/待办/日历/闹钟/天气等原有功能不受影响、已有数据完好；老闹钟仍绿是已知待定项（d3d06ce 未带入）。

### 2026-12-17 主屏幕显示名按语言本地化 + 版本升 1.0.3（构建 50018719018）
- 分支：codex/alert-me-weather-testflight；提交：c9528b6（改 10 文件，+40/−2）。背景：用户指出图标下显示名在所有语言下都是 Reminder，要求按商店名逐语言本地化；本轮只出构建上传 TestFlight，**不提交 App Store 审核**，等用户点头。改动：①新建 8 个 ios/App/App/<lang>.lproj/InfoPlist.strings，各含 CFBundleDisplayName 一条，取值与商店名冒号前段一致：zh-Hans 忘不了、ja 忘れない、de Vergiss es nicht、fr N'oublie plus、es No te olvides、pt-BR Não Esqueço、ko 잊지마、zh-Hant 忘不了（ko/zh-Hant 商店名经 ASC API appInfoLocalizations 实查：ko「잊지마: 알람·할일·캘린더·메모」、zh-Hant「忘不了：鬧鐘提醒事項」，按其他语言同一取法取冒号前段，未自创译名；界面本身无韩语/繁中，此二者仅图标名本地化）；en 基础名仍为 Reminder（Info.plist CFBundleDisplayName 未动）。②project.pbxproj 注册 InfoPlist.strings PBXVariantGroup（8 个 PBXFileReference 子项，加入 App 组与 Resources 构建阶段），knownRegions 增加 ko、zh-Hant。③Info.plist CFBundleLocalizations 增加 ko、zh-Hant（现共 en、zh-Hans、es、fr、de、ja、pt-BR、ko、zh-Hant 九种）。④MARKETING_VERSION 1.0.2 → 1.0.3（project.pbxproj 两处，仓库内无 1.0.2 残留）。注：de Vergiss es nicht（16 字符）、fr N'oublie plus（13）、es No te olvides（13）超过约 12 字符，主屏幕上可能被 iOS 截断显示，本轮按用户给定名字原样实现、未改名。本构建**不含**待定的闹钟变金修复 d3d06ce（仍在本地分支 `tint-fix-pending`，用户 2026-12-11 说先这样）：alarms.js 与发布头 2c8fcd5 的 diff 为 0。无其他功能改动，未动 App Store 元数据。自测证据：Info.plist plistlib 解析正常（基础名 Reminder、CFBundleLocalizations 九种齐全）；8 个 InfoPlist.strings 逐个严格格式解析且取值与上表逐字一致；pbxproj 对象 ID 无重复、variant group/knownRegions/Resources 注册齐全、MARKETING_VERSION 两处 1.0.3；alarms.js/notifications.js 语法全过；解析回归抽查（抽页面真实解析函数，固定 2026-12-17 10:00 北京时间）：Take medicine 12:00 and 17:00 折叠双槽、每天12点和17点吃药折叠双槽每天。运行 head SHA 已核对与 c9528b6 一致。无新 Swift 文件。
- 构建 50018719018，2026-12-17 17:24 上传（北京时间；ASC buildUploads uploadedDate 01:24:52-08:00），VALID，preReleaseVersion 为 1.0.3，已进外部组「测试」（组 ID 6fbd9c72-5f76-4a05-bdb5-5da331ba0780，组侧读回确认成员关系，组内共 37 个构建）；beta 审核已提交，记录时状态 WAITING_FOR_REVIEW（internalBuildState READY_FOR_BETA_TESTING；新 train 首个构建）。运行：https://github.com/lynliu1982-oss/alert-me/actions/runs/50018719018（release 成功；verify-processing 在其验证窗口内苹果处理仍为 WAITING_FOR_APPLE、超时标红，非代码问题，上传本身成功；构建随后转 VALID，分发步未跑完，经 ASC API 手动加组——一致性竞态 404 重试 6 次、第 7 次成功——并提交 beta 审核，读回核实）。仓库已公开，本轮走公开仓库免费额度。本构建不改订阅产品；**未提交 App Store 审核**，等用户点头；未动 App Store 元数据。
- 待真机验证：系统语言切到简中/日/德/法/西/葡/韩/繁中时，主屏幕图标下分别显示 忘不了/忘れない/Vergiss es nicht/N'oublie plus/No te olvides/Não Esqueço/잊지마/忘不了（德/法/西长名看是否被截断、截断成什么样）；英文系统仍为 Reminder；版本号显示 1.0.3；提醒/待办/日历/闹钟/天气等原有功能不受影响；老闹钟仍绿是已知待定项（d3d06ce 未带入）。
