# name-center-fix 鈥?瑙掕壊鍚嶅眳涓紙HUD / 鎴樻枟鐘舵€佹爮 / 鑿滃崟路鐘舵€侀〉 鈻?鍚嶅瓧琛岋級路 鏈€缁堟姤鍛?
- 瑙掕壊锛歴ubagent `name-center-fix`锛坉elegated by `lead`锛夛紝2026-12-08 09:0x鈥?9:4x锛圓sia/Shanghai锛?- 宸ヤ綔鐩綍锛歚D:\dq4-kit\dq4-port\pcport`
- **鍞竴鍐欏叆鑼冨洿**锛歚D:\dq4-kit\dq4-port\pcport\build\tmp\name-center-fix\`
  鏈敼 live `D:\DQ4_PC_CN`銆乣pcport\src`銆乣pcport\build\dq4pc.exe`銆侀暅鍍?BIOS/瀛楀簱/渚ц溅/瀛樻。銆佸叾瀹?agent 鐩綍銆?- 鍩哄骇锛歚build\tmp\p0-qa-merge\bin\final`锛坉q4pc.exe sha256 `AE61EA4B鈥锛?66,094,950 B锛?- **涓€鍙ヨ瘽缁撹锛歅ASS銆?* 5 绫昏鑹插悕琛岋紙閲庡 HUD銆佹垬鏂?HUD/鎴樻枟鍐呯姸鎬佹銆佽彍鍗曡鑹查€夋嫨绐椼€佸己搴﹀乏鍒楄〃 鈻?琛岋級鎸夆€滄枃鏈疄闄呭搴?+ 鍙敤鍚嶅瓧鍖衡€濆眳涓紱2/3/4 瀛椼€丆N/JP銆?x/4x 鍏ㄩ儴瀹炴祴锛涘悕瀛楀尯浠ュ閫愬儚绱?0 宸紱鎴樻枟鎸囦护绐?S2 涓庡己搴﹁鎯呭崱淇濇寔娓告垙鍘熺敓灞呬腑涓嶅姩銆?
## 0. 缁撹琛?
| 椤?| 缁撴灉 |
|---|---|
| 鍊欓€?exe锛堣嚜鍖呭惈鍗曟枃浠讹級 | `bin\cand\dq4pc.exe`锛?*sha256 `B7E59D0778272E63F01ACF373E6E7B7550E3AF7749F3F3D7D27D3B0A7E01C97A`**锛?66,103,142 B |
| 婧愮爜宸垎 | 鐩稿 p0-qa-merge merged src锛氭柊澧?`src\namecenter.cs`锛沗src\interp.cs` +5 琛?hook锛沗src\program.cs` +1 琛?dev 鐘舵€併€俻atch锛歚patch\namecenter_vs_p0qa.patch` |
| 瑕嗙洊绐楀彛 | 鈶犻噹澶?HUD 48x64@(192,160) 鈶℃垬鏂?HUD 48x64@(8,16) 鈶㈡垬鏂楀唴鐘舵€佹 48x50@(8,16) 鈶ｈ彍鍗曡鑹查€夋嫨绐?64x40@(8,32) 鈻?鍚嶅瓧琛?鈶ゅ己搴﹀乏鍒楄〃 56x56@(8,16) 鈻?鍚嶅瓧琛?|
| 涓嶅姩鐨勭獥鍙ｏ紙鍥炲綊锛?| 鎴樻枟鎸囦护绐?S2 96x72@(8,152)銆佸己搴﹁鎯呭崱 88x72@(64,32)锛堟父鎴忓師鐢熷凡鎸夊瓧鏁板眳涓級锛涘璇?娑堟伅姝ｆ枃鍐呭祵鍚嶏紱鍏跺畠鍥哄畾绐楀彛 |
| 浣嶇Щ妯″瀷 | 鍚嶅瓧鍖?绐楀彛鍐呭鍖猴紙鍘绘帀 鈻?鍏夋爣鏍硷級鍐呮寜 8px/瀛楀眳涓細HUD 2/3/4 瀛?= +8/+4/0px锛涜彍鍗曢€夌獥 = +12/+8/+4px锛涚姸鎬侀〉宸﹀垪琛?= +8/+4/0px锛? 瀛楀悕鍗犳弧鍚嶅瓧鍖?鈫?0 浣嶇Щ |
| 鍥為€€ | env `DQ4_NAMECENTER=0`锛堥€愬瓧鑺傚洖鍒板熀绾胯涓猴級锛涙垨鐩存帴鐢ㄥ熀搴?exe `AE61EA4B鈥 |
| 楠岃瘉 | A/B 30 鍦烘櫙閫愬抚鍍忕礌锛?x soft锛? 1x/4x DS 鎴浘锛汮P title 0 宸紱panel 172/0銆乲eybind 72/0銆乶ame-input-shot 177/0銆乹uickstate(F5/F9) FAILS=0锛汣N 楠屾敹 4 鍦烘櫙瑙?搂5 |
| 鍐欏叆绾緥 | 鍙啓 `build\tmp\name-center-fix\`锛涙暟鎹?dll 涓庡熀搴у寘閫愬瓧鑺傜浉鍚岋紙搂3锛?|

## 1. 鍚嶅瓧缁樺埗鐐圭洏鐐癸紙鍏ㄩ儴鏉ヨ嚜杩愯鏈?trace 瀹炴祴锛?56x240 鍐呴儴鍧愭爣锛?
璇嗗埆鍘熺悊锛氭父鎴?UI 鏂囨湰鎵撳嵃鍑芥暟 `0x800885E8` 鍏ュ彛鐨?`a0` 鑻ョ瓑浜?RAM 瑙掕壊鍚嶈〃瀛楁
`0x800105BC + slot*0x48`锛坰lot 0..11锛?B = 4脳2B 澶х鐮?+ 0x0000 缁撳熬锛夊嵆涓衡€滆鑹插悕琛屸€濄€?`DQ4_NAMECENTER_TRACE=1` 鍙€愭鎵撳嵃绐楀彛鍑犱綍涓庝綅绉汇€?
| # | 鐣岄潰/鍦烘櫙 | 绐楀彛鍘熺偣 | 绐楀彛瀹介珮 | 鍚嶅瓧琛?y | 鈻跺厜鏍囨牸 | 鍚嶅瓧鍖猴紙鍐呭鍖哄幓鍏夋爣鏍硷級 | 涓績 x | 澶勭悊 |
|---|---|---|---|---|---|---|---|---|
| 1 | 閲庡 HUD锛堝彸涓嬶紝H/M/Lv锛?| (192,160) | 48x64 | 162 | 鏃?| x200..232 | 216 | **灞呬腑** +8/+4/0 |
| 2 | 鎴樻枟 HUD锛堝乏涓婏紝H/M/Lv锛?| (8,16) | 48x64 | 18 | 鏃?| x16..48 | 32 | **灞呬腑** +8/+4/0 |
| 3 | 鎴樻枟鍐呯姸鎬佹锛堝乏涓婏紝H/M锛?| (8,16) | 48x50 | 18 | 鏃?| x16..48 | 32 | **灞呬腑** +8/+4/0 |
| 4 | 鑿滃崟瑙掕壊閫夋嫨绐楋紙閬撳叿/瑁呭绛夐€夋嫨瑙掕壊锛?| (8,32) | 64x40 | 50 | x16..23 | x24..64 | 44 | **灞呬腑** +12/+8/+4 |
| 5 | 寮哄害椤靛乏鍒楄〃锛堚柖 闃熶紞鎴愬憳锛?| (8,16) | 56x56 | 34 | x16..23 | x24..56 | 40 | **灞呬腑** +8/+4/0 |
| 6 | 鎴樻枟鎸囦护绐?S2锛堝悕瀛楄+鎸囦护锛?| (8,152) | 96x72 | 154 | 鈥?| 娓告垙鎸?8px 瀛楀鍘熺敓灞呬腑 | 55 | 涓嶅姩锛堝洖褰掞級 |
| 7 | 寮哄害璇︽儏鍗★紙瑙掕壊淇℃伅锛?| (64,32) | 88x72 | 34 | 鈥?| 娓告垙鎸夊瓧鏁板師鐢熷眳涓紙2/3/4 瀛楄捣濮?100/96/92锛屼腑蹇冩亽 44锛?| 44 | 涓嶅姩锛堝洖褰掞級 |
| 8 | 鎴樻枟鏁屽垪琛?| (104,152) | 128x40 | 154/170 | 鈥?| 鎬墿鍚嶅垪琛紙闈炶鑹插悕琛ㄦ寚閽堬級 | 鈥?| 涓嶆秹鍙?|
| 9 | 瀵硅瘽/娑堟伅绐楀彛鍐呭祵鍚嶏紙鈥滆幈瀹夌殑鏀诲嚮锛佲€濓級 | 娑堟伅绐?| 鈥?| 鈥?| 鈥?| 姝ｆ枃娴侊紝闈炲悕瀛楄〃鎸囬拡 | 鈥?| 涓嶆秹鍙?|

> 鍚嶅瓧琛?12 妲斤細0 鑾卞畨/1 瀹夎帀濞?2 鍏嬮噷澶/3 甯冭幈/4 鐗归瞾灏煎厠/5 绫宠暰闆?6 鐜涘Ξ闆?7 鐖风埛/8 鑺欒暰闆?9 闇嶄紛鏁?10-11 灏忓锛圕N 娉ㄥ叆鍊硷級銆?> 瀹炵幇涓?slot 鏃犲叧锛堜换鎰忔Ы/浠绘剰瑙掕壊銆佸惈鐜╁鑷畾涔夊悕锛屽彧瑕佽惤鍒?12 涓悕瀛楀瓧娈典箣涓€鍗虫寜瀛楁暟灞呬腑锛夈€?
## 2. 瀹炵幇锛坄src\namecenter.cs` + `interp.cs` 2 涓?hook锛?
1. **鍏ュ彛 hook**锛氳В閲婂櫒鍦?PC=`0x800885E8`锛堝師鐢?UI 鎵撳嵃鍑芥暟鍏ュ彛锛夎皟鐢?`NameCenter.OnPrintEnter(p)`銆?   - `a0` 鈭?鍚嶅瓧琛ㄥ瓧娈碉紙12 妲姐€佸瓧娈佃捣鐐癸級鈫?鏈鎵撳嵃鏄鑹插悕锛?   - 璇荤獥鍙ｅ嚑浣曪細`[0x800E9570/74]` 鍘熺偣銆乣[0x800E9584/88]` 瀹介珮銆乣[0x800FFA3C]` 琛岄 cursor x锛?   - 鍒ゆ嵁锛歚(w==48 && cursor==8)`锛圚UD 鏃忥紝浠绘剰楂樺害锛夋垨 `((w==64||w==56) && cursor==16)`锛堚柖 鍒楄〃鏃忥級锛?   - 鐢卞悕瀛楀瓧娈垫暟鍑哄瓧鏁?n锛?B 澶х鐮併€?x0000 缁堟锛夛紱
   - 鍙敤鍚嶅瓧鍖?`areaW = w - 8 - cursor`锛堝彸鐣?绐楀彛鍐呭鍙虫部 w-8锛夆啋 浣嶇Щ `dx = (areaW - 8n)/2`锛?   - `[0x800FFA3C] += dx`锛堝彧褰卞搷鏈鐨勮捣濮?x锛夈€?2. **杩斿洖 hook**锛歅C=`0x80088794`锛堟墦鍗板嚱鏁?`jr ra` 鍓嶏級`[0x800FFA3C] -= dx` 杩樺師 鈥斺€?琛屽熬浣嶇疆/鍚庣画鍏冪礌甯冨眬涓庡熀绾垮畬鍏ㄤ竴鑷达紝**鍙湁鍚嶅瓧澧ㄨ抗鏁翠綋骞崇Щ**銆?3. 涓嶆帴绠″瓧浣?瀛楀舰/鏂囨湰/瀛楀簱/渚ц溅锛涗笉鍐?VRAM锛涘彧璇诲啓 PS1 RAM 涓や釜鍏ㄥ眬 + 鍚嶅瓧琛ㄥ彧璇汇€侰N/JP 鍚屼竴璺緞锛屽ぉ鐒堕€氱敤銆?4. 4 瀛楀悕锛欻UD `dx=0`銆佺姸鎬侀〉宸﹀垪琛?`dx=0` 鈫?鍍忕礌绾ч浂鍙樺寲锛堝疄娴?0 宸級銆?5. 鎴樻枟鎸囦护绐?S2 / 寮哄害璇︽儏鍗★細绐楀彛鍑犱綍涓嶅湪鍒ゆ嵁鍐咃紝**涓€琛屼唬鐮侀兘涓嶇**锛涘凡鐢?A/B 璇佹槑 0 宸€?
浣嶇Щ閫熸煡锛?px/瀛楋紝font1 璺緞锛汧2Menu12 12px 璺緞涓嶆秹鍙婅繖浜涚獥鍙ｏ級锛?
| 绐楀彛鏃?| areaW | n=2 | n=3 | n=4 |
|---|---:|---:|---:|---:|
| HUD锛坵48,cursor8锛?| 32 | +8 | +4 | 0 |
| 鑿滃崟閫夌獥锛坵64,cursor16锛?| 40 | +12 | +8 | +4 |
| 鐘舵€侀〉宸﹀垪琛紙w56,cursor16锛?| 32 | +8 | +4 | 0 |

**env 寮€鍏?*锛歚DQ4_NAMECENTER=0` 鍏抽棴锛堥粯璁ゅ紑鍚級锛沗DQ4_NAMECENTER_TRACE=1` 鎵撳嵃 `[namec]`/`[namec-skip]` 鍙栬瘉銆?
## 3. 婧愮爜 / 琛ヤ竵 / 鏁版嵁涓€鑷存€?
- 婧愶細`build\src\`锛? p0-qa-merge merged src 鍏ㄩ噺鎷疯礉 + 3 澶勬敼鍔級锛?  | 鏂囦欢 | 鏀瑰姩 |
  |---|---|
  | `src\namecenter.cs` | **鏂板** 176 琛岋紙瀹炵幇/缁熻/璋冭瘯锛?|
  | `src\interp.cs` | +5 琛岋紙0x800885E8 / 0x80088794 涓?hook锛?|
  | `src\program.cs` | +1 琛岋紙`[dev] namecenter ...` 鐘舵€侊級 |
- patch锛歚patch\namecenter_vs_p0qa.patch`锛坲nified diff锛屽彲鐩存帴瀵?p0-qa-merge merged src 搴旂敤锛夈€?- 鏋勫缓锛歚build\build_cs.ps1 -SelfContained -R2R`锛?NET 8.0.428 portable SDK锛屾湰鐩綍绉佹湁 `dotnet\`锛涜緭鍑?`bin\cand\`锛夈€?- 閰嶅鏁版嵁涓€鑷存€э細`bin\cand\data\`锛坒ontdb/cntext/nameinput锛夈€乣gpu_ds.dll`/`spu_ds.dll`/`System.Text.Encoding.CodePages.dll`/`uitranslate.bin`
  涓庡熀搴?p0-qa-merge final 鍖?**閫愬瓧鑺傜浉鍚?*锛坰ha256 鍏ㄧ瓑锛岃 `SHA256SUMS.txt`锛夛紱鏈敼璇戞枃/瀛楀簱/渚ц溅銆?- 鍊欓€?exe 姣斿熀搴уぇ 8,192 B锛堜唬鐮佹柊澧烇紝姝ｅ父锛夈€?
## 4. 楠岃瘉锛?x 閫愬抚 A/B 鍍忕礌 + 1x/4x 鎴浘锛?
宸ュ叿锛歚tools\run_ab.ps1`锛堝悓 state/杈撳叆/鏁版嵁锛宐aseline 涓?candidate 鍚勮窇涓€閬嶏級
+ `tools\compare_ab.py`锛堥€愬抚 diff 鍍忕礌涓?bbox/琛屽彿锛? `tools\capture_evidence.ps1`锛?x/soft 涓?4x/DS 鎴浘锛夈€?
### 4.1 A/B 鐭╅樀锛堝熀绾?= AE61EA4B锛沜andidate = 鏈寘锛沗DQ4_NAMECENTER` 鏈锛?
| 鍦烘櫙 | 甯?| 鍙樺寲甯?| 宸紓 bbox锛堝悕瀛楄鍐咃級 | 鍒ゅ畾 |
|---|---:|---:|---|---|
| m1_field_menu锛堥噹澶?HUD 2 瀛楋紝CN锛?| 16 | 14 | (200,164)-(224,175) | 浠?HUD 鍚嶅瓧琛?|
| n1_status锛堝己搴﹂〉鍦ㄥ眰锛孋N锛?| 16 | 14 | 琛?164-174锛圚UD锛? 琛?36-46锛堝乏鍒楄〃锛?| 浠呬袱澶勫悕瀛楄 |
| s2_battlecmd锛堟垬鏂楁寚浠わ紝CN锛?| 3 | 2 | (16,20)-(40,31) | 浠呮垬鏂?HUD锛汼2 0 宸?|
| x_battle_intro锛堟垬鏂楀唴 HUD 48x50锛?| 9 | 3 | 琛?20-30 | 浠呮垬鏂?HUD 鍚嶅瓧琛?|
| hud_bat_n2 / n3 / n4 | 13 | 7/7/0 | (16,20)-(40/44,31) / 鏃?| 2/3 瀛?+8/+4锛? 瀛?0 宸?|
| hud_field_n3 / n4 | 6 | 5/0 | (200,164)-(228,175) / 鏃?| 3 瀛?+4锛? 瀛?0 宸?|
| menu_char_n2 / n3 / n4 | 7 | 6/6/4 | 琛?52-62锛?鍚屽抚 HUD 琛岋級 | +12/+8/+4锛涒柖 涓嶅姩 |
| stat_list_n2 / n3 / n4 | 8 | 7/7/0 | 琛?36-46 / 鏃?| +8/+4/0 |
| jp_field_n2 / n3 | 6 | 5/5 | HUD 鍚嶅瓧琛?| JP 妯″紡鍚屾牱鐢熸晥 |
| jp_bat_n2 / n3 | 13 | 7/7 | 鎴樻枟 HUD 鍚嶅瓧琛?| JP 妯″紡鍚屾牱鐢熸晥 |
| jp_menu_n2 / n3銆乯p_stat_n2 / n3 | 7-8 | 6-7 | 瀵瑰簲鍚嶅瓧琛?| JP 妯″紡鍚屾牱鐢熸晥 |
| church / shop / title / nameinput / jp_*4 瀛?| 6-9 | **0** | 鈥?| **0 鍍忕礌宸?* |

- 閫愬抚鏍稿锛氭墍鏈夊彉鍖栧抚鐨勨€滃彉鍖栬闆嗗悎鈥濋兘鍙寘鍚搴斿悕瀛楄锛堝 164-174 / 20-30 / 52-62 / 36-46锛夛紝
  娌℃湁绐楀彛杈规/HP/MP/绛夌骇/鏁板瓧鍒?鍏夋爣/鍏跺畠鍒楃殑鍙樺寲銆?- 鍚嶅瓧 ink 涓績瀹炴祴锛堢敱 trace 璧峰 x 鎺ㄥ緱锛夛細HUD 閲庡 216銆佹垬鏂?32锛涜彍鍗曢€夌獥 44锛涚姸鎬侀〉宸﹀垪琛?40锛?  2/3/4 瀛楄捣濮?x 鍒嗗埆涓猴紙閲庡 208/204/200銆佹垬鏂?24/20/16銆佽彍鍗?36/32/28銆佸垪琛?32/28/24锛夆啋 ink 涓績鎭掔瓑浜庡悕瀛楀尯涓績銆?
### 4.2 1x / 4x 鎴浘璇佹嵁锛坄shots\`锛?
| 鍥?| 鍐呭 |
|---|---|
| `ev_field_hud_n2_1x.png` / `_4x.png` | 閲庡 HUD銆岃幈瀹夈€嶅熀绾垮乏瀵归綈 vs 鍊欓€夊眳涓紙1x/DS4x锛?|
| `ev_field_hud_n4_1x.png` / `_4x.png` | 閲庡 HUD 4 瀛楀悕锛? 浣嶇Щ瀵圭収锛?|
| `ev_battle_hud_n2_1x/_4x`銆乣ev_battle_hud_n3_1x/_4x` | 鎴樻枟宸︿笂鐘舵€佹 2/3 瀛楀眳涓?|
| `ev_menu_char_n2_1x/_4x`銆乣ev_menu_char_n4_1x/_4x` | 鑿滃崟瑙掕壊閫夋嫨绐?鈻?琛屽悕瀛楀眳涓紙鈻?鍥哄畾锛?|
| `ev_stat_list_n2_1x/_4x`銆乣ev_stat_list_n3_1x/_4x` | 寮哄害宸﹀垪琛?鈻?琛屽悕瀛楀眳涓紙鈻?鍏ㄥ憳琛屽浐瀹氾級 |
| 鍘熷甯?| `work\evidence\<case>_{base,cand}_{1x,4x}\shots\final.png`锛?024x960 = DS res4/scanout4锛?|

### 4.3 鍥炲綊锛坈andidate exe锛?
| 椤?| 缁撴灉 |
|---|---|
| JP title锛坄title_game_jp` 120 甯э紝JP 鏃?CN 璧勬簮锛?| 涓庡熀绾?**閫愬抚 0 鍍忕礌宸?*锛坉iff_bbox=None锛?|
| `--panel-selftest`锛堣缃潰鏉匡級 | **PASS=172 FAIL=0** |
| `--keybind-selftest`锛堢粍鍚堥敭/INI锛?| **PASS=72 FAIL=0** |
| `--name-input-shot`锛堜腑鏂囧彇鍚嶈鐩栧眰 36 鎬侊級 | **PASS=177 FAIL=0** |
| `--quickstate-test 5`锛團5/F9 瀛樿/鍙屽崱锛?| **FAILS=0** |
| CN 楠屾敹锛? 鍦烘櫙锛歱rologue/church/menu/battle锛?| 瑙?搂5 |
| 鎴樻枟鎸囦护绐?S2 / 寮哄害璇︽儏鍗?| A/B 0 鍍忕礌宸?|
| 12px 鑿滃崟锛團2Menu12 S1/S2/S3/S10锛?| 鏈疄鐜颁笉瑙﹀叾绐楀彛/瀛椾綋璺緞锛汚/B church/shop/menu 鍦烘櫙 0 宸?|

## 5. 澶嶇幇锛坰tate / 娉ㄥ叆 / 鍛戒护锛?
- savestate锛坄states\`锛屾簮涓?p0-qa-merge\states 鎷疯礉锛夛細`state_town1.bin`銆乣townC.bin`銆乣qa_battlecmd.bin`銆乣state_bat_ok.bin`銆乣state_s01b.bin`銆乣long_shop_open.bin`銆乣title_game_cn/jp.bin`銆乣entry2.bin`銆?- 鍚嶅瓧 2/3/4 瀛?RAM 娉ㄥ叆锛堟敼 savestate 鍐?RAM + 閲嶇畻 CRC锛屼笉浼€犲瓨妗ｏ級锛?  `tools\inject_names.py <in.bin> <out.bin> 0=ECADE549`锛堣幈瀹?2 瀛楋級/ `0=E549ECA9E4E2`锛堝畨鑾夊 3 瀛楋級/ `0=E260EEBDE4AEE4A8`锛堝厠閲屽か澶?4 瀛楋級锛?  JP锛歚0=83898343`锛堛儵銈?2 瀛楋級/ `0=837583898343`锛堛儢銉┿偆 3 瀛楋級銆?- 澶嶇幇閰嶆柟锛堜笌楠屾敹 agent 涓€鑷达級锛?  - 鑿滃崟瑙掕壊閫夋嫨绐楋紙64x40锛夛細`--load-state state_town1.bin --frames 420 --press 20:13:10 --press 80:6:8 --press 140:13:8 --cn ...`锛坒 8346 璧风ǔ瀹氾級
  - 寮哄害宸﹀垪琛紙56x56锛夛細`--frames 520 --press 20:13:10 --press 80:6:8 --press 140:6:8 --press 200:13:8`锛坒 8406 璧凤級
  - 閲庡 HUD锛歚--load-state townC.bin --frames 60 --press 10:13:8`锛坒 7512 璧峰悕瀛楄鍙锛?  - 鎴樻枟 HUD/鎸囦护锛歚--load-state qa_battlecmd.bin --frames 12`锛坒 9838锛夛紱鎴樻枟鍐?48x50 妗嗭細`state_bat_ok.bin --frames 260`
- 杩愯锛堝€欓€夊寘锛夛細
  `dq4pc.exe --bios <Scph1001.bin> --image <DQ4_JP.img> --load-state <state> --memcard <blank.mcr> --cntext data\cntext\cntext_inject.bin --cn --fontdb data\fontdb\fontdb_font2.bin --frames N --shot <dir> --shot-every K --gpu-soft`锛?x锛歚--gpu-ds --gpu-ds-dll gpu_ds.dll --gpu-ds-res 4 --gpu-ds-scanout 4 ...`锛?- 涓€閿瘉鎹噸璺戯細`powershell -File tools\run_ab.ps1` + `python -X utf8 tools\compare_ab.py`锛沗powershell -File tools\capture_evidence.ps1` + `python -X utf8 tools\compose_evidence.py`銆?
## 6. 鍥為€€

| 鏂瑰紡 | 鍋氭硶 |
|---|---|
| 杩愯鏈熷叧闂紙涓嶆崲 exe锛?| 鍚姩鍓?`set DQ4_NAMECENTER=0` 鈫?涓庡熀绾?AE61EA4B 琛屼负閫愬瓧鑺備竴鑷达紙A/B 棰勬湡 0 宸級 |
| 鏁村寘鍥為€€ | 鐢ㄥ熀搴?`build\tmp\p0-qa-merge\bin\final`锛坰ha `AE61EA4B鈥锛夌洿鎺ユ浛鎹㈠€欓€夊寘鍐?exe |
| 婧愮爜鍥為€€ | 涓嶅簲鐢?`patch\namecenter_vs_p0qa.patch`锛屾垨鍒犻櫎 `src\namecenter.cs` + 鎾ら攢 interp/program 涓ゅ patch锛坧atch 鍙?`git apply -R`锛?|

## 7. 闄愬埗 / 杈圭晫

- 鍒楄〃琛屽眳涓槸 lead 瑁佸喅鍚庣殑鍙ｅ緞锛氬悕瀛楀尯 = 鍐呭鍖哄幓鎺?鈻?鍏夋爣鏍硷紱**鈻?鍏夋爣銆佸簭鍙峰垪銆佽璺濄€佸叾瀹冨垪鍧囦笉鍔?*銆?- 鎴樻枟鎸囦护绐?S2銆佸己搴﹁鎯呭崱涓烘父鎴忓師鐢熸寜瀛楁暟灞呬腑锛屾湭鏀癸紱鑻ュ悗缁姹傜粺涓€鏀逛负鈥滃悕瀛楀尯涓績鈥濓紝闇€鍙︾珛椤癸紙浼氭敼鍙樼幇鏈夊洖褰掑熀绾匡級銆?- 浠呰鐩栨父鎴忓師鐢?font1锛?px锛塙I 鏂囨湰璺緞涓€滄枃鏈寚閽?瑙掕壊鍚嶈〃瀛楁鈥濈殑鍚嶅瓧琛岋紱瀵硅瘽/娑堟伅姝ｆ枃鍐呭祵鍚嶅瓧锛堟鏂囨祦锛変笉灞呬腑銆?- 4 瀛楀悕鍦?HUD/鐘舵€侀〉宸﹀垪琛?0 浣嶇Щ锛堝悕瀛楀尯鎭板ソ婊℃牸锛夛紝绗﹀悎棰勬湡銆?- 12px锛團2Menu12锛夌櫧鍚嶅崟绐楀彛涓嶅惈涓婅堪鍚嶅瓧琛岋紝浜岃€呬笉浜ゅ弶锛涙湰瀹炵幇涓嶄緷璧栧瓧浣撴湇鍔★紝JP 妯″紡鍚屾牱鐢熸晥銆?- 鏈仛閫愬抚鐪熺獥鍙ｏ紙--window锛変汉宸ヨ瘯鐜╋紱headless 閫愬抚 + 1x/4x + 鐙珛 QA 鐭╅樀涓洪獙鏀朵緷鎹€?
## 8. 璇佹嵁绱㈠紩锛堟湰鐩綍锛?
| 璺緞 | 璇存槑 |
|---|---|
| `REPORT.md` | 鏈姤鍛?|
| `STATUS.md` | 缁欓獙鏀?agent 鐨勫叡浜憳瑕侊紙鍚渶缁?sha/鍙ｅ緞锛?|
| `bin\cand\` | **鏈€缁堝€欓€夊寘**锛坉q4pc.exe + data + dll + README + SHA256SUMS.txt锛?|
| `patch\namecenter_vs_p0qa.patch` | 婧愮爜琛ヤ竵锛? 鏂囦欢锛?|
| `build\src\` / `build\build_cs.ps1` | 婧愮爜涓庢瀯寤鸿剼鏈紙绉佹湁 dotnet SDK锛?|
| `shots\ev_*.png` | 1x/4x 鍚嶅瓧琛屽眳涓墠鍚庡鐓у浘锛?6 寮狅級 |
| `work\ab\ab_summary.json` | A/B 30 鍦烘櫙閫愬抚 diff 姹囨€?|
| `work\evidence\` | 1x/4x 鍘熷鎴浘锛坆ase/cand锛?|
| `work\sweep\` | 鍏ㄥ満鏅悕瀛楃粯鍒剁偣鐩樼偣鏃ュ織锛坄[namec]`/`[namec-skip]`锛?|
| `tools\` | run_ab / compare_ab / capture_evidence / compose_evidence / states 娉ㄥ叆 / state_patch |
| `logs\` | 鏋勫缓/鑷祴鏃ュ織 |


