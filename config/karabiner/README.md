# Karabiner-Elements の設定

キーの入れ替えの設定は karabiner.json にある。
各ルールの目的は、ルールごとの `_comment` に書いている。

## 機器の識別子

karabiner.json では、キーボードやマウスを `vendor_id` と `product_id` で見分けている。
同じ TrackPoint Keyboard II でも、接続のしかたによって `product_id` が変わる。

| 機器 | 接続 | vendor_id | product_id |
| --- | --- | --- | --- |
| TrackPoint Keyboard II | USB レシーバー | 6127 | 24814 |
| TrackPoint Keyboard II | Bluetooth | 6127 | 24801 |
| マウス（Logitech） | USB レシーバー | 1133 | 50475 |

2 つの接続でキーの入れ替えの設定がそろっていない（たとえば無変換キーは、USB レシーバーでは左 option、Bluetooth では英数になる）。
ルールのうち ThinkPad キーボード向けのものは、両方の `product_id` を条件に入れている。

接続中の機器の `product_id` は、Karabiner-EventViewer の Devices タブで確認できる。
