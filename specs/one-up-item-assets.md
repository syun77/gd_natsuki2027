# 時計アイテム素材と配置

原画は [時計のデザイン](one-up-item-art.md) に基づく透明な32×32の `images/items/time_clock.svg`。Godot用 `assets/items/time_clock.svg` と同一に保つ。Sprite2Dのみ1.5倍にし、最近傍で48×48px表示する。

ステージの `Foods` TileMapLayerと配置セル・source0/alternative0〜10はマップ/エディタの現行データ契約として保持する。全11IDとも `scenes/items/one_up.tscn` を生成する。同じシーンを使うため、どのIDでペイントしても効果は同じ。専用TileSetは `assets/items/one_up_tileset.tres`。MapEditではカテゴリ/候補とも「+30秒」。既存編集セッションのセルもそのまま取り込める。検証マップは36配置。生成原本は `stage_layout.gd` の `ONE_UPS`。手編集マップを生成器で上書きしない。

Area2Dはbit32、プレイヤーbit2を監視し、接触またはガム手元到達で一度だけ回収する。判定は現行配置の操作感を保つ半径36px。地形・箱とは衝突しない。残り時間を30秒延長する。ミント色の「+30秒」が0.65秒で32px上昇し、取得音と獲得粒子を再生する。

Gameのcollection_allowedで死亡/ゲームオーバー/クリア/退出確定後の取得を止める。配置時のparent pathとlocal positionで取得を識別し、ガム移動後も死亡復帰で再生成しない。手動retry/new gameでは再配置する。

[時間調整](time-adjustments.md)、[ガム回収](one-up-gum-reel.md)、[取得演出](one-up-collect-effect.md)、[待機演出](one-up-idle-effect.md)を参照。制作資料の料理原画は `images/foods/` に保管し、runtimeには含めない。

検証: `tools/verify_one_up_collectibles.gd`、`verify_one_up_reel.gd`、`verify_time_changes.gd`、`verify_mapedit.gd`（最後は--editor付き）。
