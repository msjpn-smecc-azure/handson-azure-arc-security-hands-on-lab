# モジュール 3: Microsoft Defender for Servers の有効化と構成

このモジュールでは、Azure Arc に接続したサーバーに Microsoft Defender for Servers を有効化し、構成します。

## 目標

- Microsoft Defender for Cloud を有効化する
- Azure Arc 接続サーバーに Defender for Servers を有効化する
- Defender プランの機能を確認する
- 脆弱性評価を設定する

## Defender for Servers の料金

Microsoft Defender for Servers には以下のプランがあります：

1. **Plan 1（基本機能）**: $4.906/サーバー/月
   - Defender for endpoint と統合し、EDR（検出と対応）を中心とした基本保護を提供

2. **Plan 2（高度な機能）**: $14.60/サーバー/月
   - Plan 1 のすべての機能
   - エージェントレス スキャン（脆弱性・マルウェア・シークレットなど）
   - コンプライアンス評価（規制基準や Microsoft クラウドセキュリティベンチマーク対応）
   - OS 更新・構成評価、ファイル整合性監視、Just-In-Time アクセス制御、ネットワークマップ
   - Defender Vulnerability Management Premium 機能＋特定データ型の無料インジェスト枠

このラボでは **Plan 2** を使用します。

## タスク 1: Microsoft Defender for Cloud を有効化する

> [!CAUTION]
> 以下はサブスクリプション全体で Defender for Servers を有効化する手順です。\
> サブスクリプション配下の全てのサーバーに適用されるため、その台数分の料金が発生することに注意が必要です。

> [!NOTE]
> 特定のサーバーのみに有効化したい場合は、[Defender for Endpoint の適用（自動）- 個別適用の手順](https://github.com/msjpn-smecc-azure/handson-server-security/blob/main/docs/10-defender.md#defender-for-endpoint-%E3%81%AE%E9%81%A9%E7%94%A8%E8%87%AA%E5%8B%95) を参照してください。

1. [Azure ポータル](https://portal.azure.com)にサインインします。
2. 検索バーに「**Microsoft Defender for Cloud**」と入力し、表示されるサービスをクリックします。
3. 初めて利用する場合は、ウェルカムページが表示されます。「**アップグレード**」をクリックします。
4. 「**管理**」セクションから「**環境設定**」をクリックします。
5. サブスクリプションを選択します。
6. 「**Defender プラン**」タブをクリックします。
7. 「**設定と監視**」セクションで、「**Defender for Servers プラン 2**」を選択します。
8. 「**保存**」をクリックします。

![Defender プランの有効化](../images/module3/defender-plans.png)

## タスク 2: Defender エージェントのインストール状態の確認

> [!NOTE]  
> Defender for Servers を有効化してから、エージェント（MDE.Windows 拡張機能）が自動的にインストールされるまで **15〜30 分程度**かかる場合があります。拡張機能が表示されない場合は、しばらく待ってからページを更新してください。

1. Azure ポータルで「**Azure Arc**」→「**マシン - Azure Arc**」に移動します。
2. 対象の Arc 対応サーバをクリックします。
3. 左側のメニューの設定から「**拡張機能**」をクリックします。
4. 次の拡張機能がインストールされていることを確認します：
   - MDE.Windows

> [!NOTE]  
> 30 分以上経過してもエージェントがインストールされない場合は、以下を確認してください：
>
> - サーバーがインターネットに接続できているか
> - Azure Arc エージェントのステータスが「接続済み」になっているか
> - Defender for Servers プランが正しく有効化されているか

![Defender エージェントの確認](../images/module3/defender-extensions.png)

## タスク 3: 脆弱性評価の設定

脆弱性評価はDefenderで機能を有効化することで自動展開されます。

1. Azure ポータルで Microsoft Defender for Cloud へ移動
1. [管理]-[環境設定] へ移動
1. 対象サブスクリプションを開く
1. [設定]-[Defender プラン] にて、 クラウドワークロード保護(CWPP) の 「サーバー」にある「設定」を選択
1. 「マシンの脆弱性評価」を「オン」に変更

> [!NOTE]  
> 脆弱性評価機能は有効化してから展開、検査、反映まで数時間かかる場合があります。
> 翌日以降でご確認ください。


## タスク 4: Defender for Servers のコンプライアンス状態の確認

1. Microsoft Defender for Cloud の左側のメニューから「**インベントリ**」をクリックします。
2. リソースのフィルタを設定して「マシン - Azure Arc」を選択します。
3. 対象の Azure Arc 対応サーバを確認し、推奨事項を確認します。これらの推奨事項は、時間と共に更新されます。

![Defender 推奨事項確認](../images/module3/defender-reccomend-check.png)

## 次のステップ

これで、Azure Arc に接続したサーバーに Microsoft Defender for Servers が正常に有効化されました。
次のモジュールでは、Update Manager を使ったパッチ管理を行います。

[モジュール 4: Azure Arc 対応サーバーの Update Manager](./module04.md)に進みます。