# モジュール 1: Azure Arc 環境の準備

このモジュールでは、Azure Arc でサーバーをオンボーディングするための環境準備を行います。

## 目標

- Azure サブスクリプションの確認
- 必要な Azure リソースプロバイダーの登録
- Azure Arc のリソースグループを準備
- 環境の選択と準備（2 つのオプション）
  - オプション A: Azure VM を使用したシミュレーション環境
  - オプション B: 既存のオンプレミス環境の使用
- 通信要件の確認
- Windows Server 2012/2012 R2 の追加設定（該当する場合）

## 課金に関する注意事項

このハンズオンラボでは、以下の Azure リソースを使用します。これらのリソースには費用が発生します：

| 項目 | SKU | 価格表 |
|---|---|---|
| **Windows Server 仮想マシン** | Standard_D2s_v3 | [Azure Virtual Machine 価格](https://azure.microsoft.com/ja-jp/pricing/details/virtual-machines/windows/?msockid=300b641468f0694b2ee6716469a968e1) |
| **Microsoft Defender for Servers** | Plan 2 | [Microsoft Defender for Servers 価格](https://azure.microsoft.com/ja-jp/pricing/details/defender-for-cloud/?msockid=300b641468f0694b2ee6716469a968e1) |

全体の見積もりについては、[Azure 料金計算ツール](https://azure.microsoft.com/ja-jp/pricing/calculator/)を参照してください。

> [!NOTE]  
> **コスト削減のポイント**:
> 
> - ラボが完了したら、すぐにリソースをクリーンアップしてください
> - VM 作成時に自動シャットダウンを設定してください
> - 不要な時間帯は VM を停止状態にしてください


## タスク 1: Azure サブスクリプションの確認

1. [Azure ポータル](https://portal.azure.com)にサインインします。
2. 上部の検索バーで「**サブスクリプション**」と入力し、表示されるサービスをクリックします。
3. サブスクリプションの一覧が表示されます。使用するサブスクリプションがアクティブ状態であることを確認します。
4. サブスクリプション名をクリックして詳細を確認できます。サブスクリプションの状態が「アクティブ」であることを確認します。

![Azure サブスクリプションの確認](../images/module1/subscription-check.png)

## タスク 2: 必要な Azure リソースプロバイダーの登録

このハンズオンラボで必要なリソースプロバイダーを登録します。

1. Azure ポータルの検索バーで「**サブスクリプション**」と入力し、表示されるサービスをクリックします。
2. 使用するサブスクリプションをクリックします。
3. 左側のメニューから「**リソースプロバイダー**」をクリックします。
4. 検索バーに「**Microsoft.HybridCompute**」と入力し、表示されたリソースプロバイダーが「登録済み」でない場合は、選択して「**登録**」をクリックします。
5. 同様に、以下のリソースプロバイダーも登録されていることを確認します：
   - Microsoft.GuestConfiguration
   - Microsoft.HybridConnectivity
   - Microsoft.AzureArcData ※SQL Sever の Azure Arc 登録を行う場合のみ

![リソースプロバイダーの登録](../images/module1/resource-providers.png)

## タスク 3: Azure Arc 対応サーバーのリソースグループを作成する

1. Azure ポータルの検索バーに「**リソースグループ**」と入力し、表示されるサービスをクリックします。
2. 「**作成**」をクリックします。
3. 以下の設定を入力します：
   - **サブスクリプション**: ご使用のサブスクリプション
   - **リソースグループ**: `rg-arcservers` (任意)
   - **地域**: お近くのリージョン
4. 「**確認および作成**」をクリックし、検証が完了したら「**作成**」をクリックします。

![リソースグループの作成](../images/module1/create_resource_group.png)

## タスク 4: 環境の選択と準備

このラボでは、以下の 2 つの方法からお好みの方法を選択できます：

- **オプション A**: Azure VM を使用したシミュレーション環境
- **オプション B**: 既存のオンプレミスサーバー環境を使用

### 前提条件（共通）

- Windows Server がインストールされた仮想マシンまたは物理サーバー（以下のバージョンがサポートされています）
  - Windows Server 2022
  - Windows Server 2019
  - Windows Server 2016
  - Windows Server 2012 R2
  - Windows Server 2012

    詳細は[こちら](https://learn.microsoft.com/ja-jp/azure/azure-arc/servers/prerequisites#supported-environments)

- 管理者権限を持つアカウント

> [!CAUTION]  
> Windows Server 2012/2012 R2 を使用する場合、以下の追加作業が必要です
>
> - WMF (Windows Management Framework) 5.1 のインストール
> - サービススタック更新プログラム（SSU）のインストール
>
> これらの設定手順は、タスク 4.1「Windows Server 2012/2012 R2 の追加設定」で説明します。

### オプション A: Azure VM を使用したシミュレーション環境のセットアップ

このオプションでは、`infra/azuredeploy.json` を使って Azure VM を自動デプロイし、オンプレミス環境をシミュレーションします。

> [!NOTE]  
> このテンプレートには、Azure Arc 検証用の事前準備（PowerShell 実行ポリシー変更、ゲストエージェント停止、Azure IMDS 宛て通信ブロック、VM 自動シャットダウン設定）が含まれています。

1. Azureポータルを開き、次の ARMテンプレート を開く

      [![Deploy to Azure](https://aka.ms/deploytoazurebutton)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Fmsjpn-smecc-azure%2Fhandson-azure-arc-security-hands-on-lab%2Frefs%2Fheads%2Fdevelop%2Finfra%2Fazuredeploy.json)

      (*) 手動実行する場合、 [deploy.json](../infra/azuredeploy.json) を利用

1. カスタム デプロイ

    1. 以下を入力して「確認と作成」

        - サブスクリプション: (任意)
        - リソースグループ: (任意)
        - リージョン: `Japan East`
        - VM Name: (任意)
        - Admin Username: (任意)
        - Admin Password: (任意)

    1. 内容確認して「作成」

1. デプロイ完了待ち ☕

1. **作成した仮想マシンを「再起動」**


> [!TIP]  
> Arcが利用可能な仮想マシンになっているかどうか、作成した仮想マシンに入って以下の観点を確認することで、確認できます。
> - "ゲストエージェント無効化" の確認
> 
>     次のコマンドを PowerShell で実行
> 
>     ```
>     Get-Service WindowsAzureGuestAgent | Select-Object Name, Status, StartType
>     ```
> 
>     期待値
>     - `Status : Stopped`
>     - `StartType : Disabled`
> 
>     ダメなら次を実行
> 
>     ```
>     Set-Service WindowsAzureGuestAgent -StartupType Disabled -Verbose
>     Stop-Service WindowsAzureGuestAgent -Force -Verbose
>     ```
> 
> - Azure IDMS エンドポイントへのアクセスをブロック
> 
>     「セキュリティが強化された Windows Defender ファイアウォール (Windows Defender Firewall with Advanced Security)」を開き、「送信の規則 (Outbound Rules)」に以下が含まれている
> 
>     - Block access to Azure IMDS (169.254.169.254)
>     - Block access to Azure Local IMDS (169.254.169.253)
> 
>     ダメなら上記のBlockを手動で追加

### オプション B: 既存のオンプレミスサーバー環境の確認

このオプションでは、既存のオンプレミス環境のサーバーを使用します。

#### 事前確認事項

1. Windows Server マシンに管理者としてログインします。
2. サーバーマネージャーを開き、「**ローカルサーバー**」をクリックします。
3. 「**IE セキュリティ強化の構成**」の設定が「**オフ**」になっていることを確認します（管理者のみ）。

#### プロキシ設定の確認（プロキシ環境を使用している場合）

1. スタートメニューを右クリックし、「**Windows PowerShell (管理者)**」を選択します。
2. 次のコマンドを実行して、システム全体のプロキシ設定を確認します:

```powershell
netsh winhttp show proxy
```

> [!IMPORTANT]
> WinHTTP の設定だけでは Azure Connected Machine エージェントのプロキシは構成されません。オンボーディングスクリプトの生成時にプロキシ URL を指定してください。インストール後のエージェント固有の設定方法は、[公式のプロキシ設定手順](https://learn.microsoft.com/ja-jp/azure/azure-arc/servers/manage-agent-proxy-settings)を参照してください。拡張機能には別途プロキシ設定が必要な場合があります。

## タスク 4.1: Windows Server 2012/2012 R2 の追加設定

> [!CAUTION]  
> このタスクは Windows Server 2012 または Windows Server 2012 R2 を使用する場合のみ実行してください。

Windows Server 2012/2012 R2 では、Azure Arc エージェントの要件を満たすために以下の追加設定が必要です：

### Windows Management Framework (WMF) 5.1 のインストール

- Azure Arc 用エージェントインストールには、Windows PowerShell 4.0 以降が必要です。現在、PoweShell 4.0 移行を新規で入手するには WMF 5.1 のインストールが必要です。
- WMF 5.1 を[こちら](https://www.microsoft.com/en-us/download/details.aspx?id=54616)からインストールしてください。
- インストール完了するには、OS の再起動が必要です。

### サービススタック更新プログラム（SSU）のインストール

- 2023 年 8 月移行にリリースされたバージョン以降の更新プログラムのいずれかがインストールされていることをご確認ください。
- 最新の SSU 更新プログラムの詳細については[こちら](https://portal.msrc.microsoft.com/security-guidance/advisory/ADV990001)
-

※ Azure Arc ESU を構成するためには、OS に応じたサービススタック更新プログラム（SSU）のインストールが必要となります。

## タスク 5: 通信要件の確認

以下は、[Connected Machine エージェントのネットワーク要件](https://learn.microsoft.com/ja-jp/azure/azure-arc/servers/network-requirements?tabs=azure-cloud)に基づく、**Azure パブリッククラウド** 向けの要件です。
許可先は変更されることがあるため、実施時にはリンク先の最新情報も確認してください。

### 通信の基本要件

- 対象サーバーからの **HTTPS アウトバウンド通信（TCP 443）** を許可します。  
  Azure Arc エージェントのためにインバウンドポートを開放する必要はありません。  
  ESU の証明書更新では TCP 80 も使用します。
- 対象の FQDN を名前解決でき、正式に署名されたサーバー証明書を検証できることを確認します。  
  通知には持続的な WebSocket 接続も使用されるため、ファイアウォールやプロキシで妨げないようにしてください。
- TLS 1.2 または TLS 1.3 を使用します。  
  Windows 版エージェント 1.56 以降では、使用する TLS バージョンに対応した暗号スイートの構成も必要です。  
  詳細は[公式の暗号化プロトコル要件](https://learn.microsoft.com/ja-jp/azure/azure-arc/servers/network-requirements#cryptographic-protocols)を参照してください。
- プロキシを使用する場合は、エージェントとオンボーディングを実行するマシンの両方で必要な通信を許可します。

### インストール・更新時の通信先

| 通信先 | 用途 | 必要となるタイミング | Private Link 対応 |
| --- | --- | --- | --- |
| `download.microsoft.com` | Windows 用インストールパッケージの取得 | インストール時および自動更新時 | パブリック |
| `packages.microsoft.com` | Linux 用インストールパッケージの取得 | インストール時および自動更新時 | パブリック |


### エージェントの接続・運用に必要な通信先

| 通信先 | 用途 | 必要となるタイミング | Private Link 対応 |
| --- | --- | --- | --- |
| `login.microsoftonline.com` | Microsoft Entra ID のグローバルトークンエンドポイント。オンボーディング時およびリージョン別エンドポイントに接続できない場合に使用 | 常時 | パブリック |
| `*.login.microsoft.com` | 通常運用時の Microsoft Entra ID リージョン別トークンエンドポイント | 常時 | パブリック |
| `pas.windows.net` | Microsoft Entra ID | 常時 | パブリック |
| `management.azure.com` | Azure Resource Manager による Arc サーバーリソースの作成・削除 | 接続・切断時 | 原則パブリック（リソース管理用の Private Link を別途構成した場合を除く） |
| `*.his.arc.azure.com` | メタデータおよびハイブリッド ID サービス | 常時 | 対応 |
| `*.guestconfiguration.azure.com` | 拡張機能管理および Machine Configuration | 常時 | 対応 |
| `guestnotificationservice.azure.com`、`*.guestnotificationservice.azure.com` | 拡張機能と接続シナリオの通知 | 常時 | パブリック |
| `azgn*.servicebus.windows.net` または `*.servicebus.windows.net` | 拡張機能と接続シナリオの通知 | 常時 | パブリック |

- `*.login.microsoft.com` のワイルドカードを許可できない場合は、Arc サーバーを登録する各リージョンの `<region>.login.microsoft.com` を許可します。Japan East の例は `japaneast.login.microsoft.com` です。グローバルエンドポイントへのフォールバックだけに依存しないでください。
- Service Bus の個別 FQDN が必要な場合は、[公式手順](https://learn.microsoft.com/ja-jp/azure/azure-arc/servers/network-requirements?tabs=azure-cloud#urls)に従い、`https://guestnotificationservice.azure.com/urls/allowlist?api-version=2020-01-01&location=japaneast` から確認できます。取得した通信先は定期的に見直してください。
- Private Link を使用しても、表で「パブリック」とした通信先は引き続き必要です。詳細は [Azure Arc Private Link の構成](https://learn.microsoft.com/ja-jp/azure/azure-arc/servers/private-link-security)を参照してください。

### 利用する機能に応じて追加する通信先

| 通信先 | 必要な機能・条件 | Private Link 対応 |
| --- | --- | --- |
| `*.servicebus.windows.net` | Azure から SSH または Windows Admin Center を使用 | パブリック |
| `*.waconazure.com` | Windows Admin Center を使用 | パブリック |
| `*.blob.core.windows.net` | VM Applications のパッケージのデプロイ・更新 | パブリック |
| `*.<region>.arcdataservices.com` | Azure Arc 対応 SQL Server のデータ処理・テレメトリ・パフォーマンス監視（TLS 1.2 または 1.3） | パブリック |
| `<azure-keyvault-name>.vault.azure.net`、`graph.microsoft.com` | Azure Arc 対応 SQL Server で Microsoft Entra 認証を使用 | パブリック |
| `www.microsoft.com/pkiops/certs` | Azure Arc による ESU の中間証明書更新（HTTP/TCP 80 および HTTPS/TCP 443）。自動更新には常時、手動取得では取得時に必要 | パブリック |
| `dls.microsoft.com` | ホットパッチ、Windows Server Azure 特典、Windows Server 従量課金制のライセンス検証 | パブリック |
| `dc.services.visualstudio.com` | 旧エージェントのオプションのテレメトリ。バージョン 1.24 以降では不使用 | パブリック |

`<region>` は登録先リージョンの名前から空白を除いた値（例: `japaneast`）に置き換えます。ESU のみに用途を限定する場合は、`login.windows.net` などを含む[公式の ESU 専用エンドポイント一覧](https://learn.microsoft.com/ja-jp/azure/azure-arc/servers/network-requirements?tabs=azure-cloud#subset-of-endpoints-for-esu-only)も確認してください。

> [!IMPORTANT]
> 上記は Connected Machine エージェントを中心とした一覧です。このラボで使用する以下のサービスには、別途通信要件があります。
>
> - **Microsoft Defender for Servers / Defender for Endpoint（モジュール 3）**: [公式のネットワーク接続要件](https://learn.microsoft.com/ja-jp/defender-endpoint/configure-environment)に従い、OS、接続方式、データ保存先に対応する URL を許可してください。
> - **Azure Update Manager（モジュール 4）**: [公式の前提条件](https://learn.microsoft.com/ja-jp/azure/update-manager/prerequisites#network-planning)に従い、Windows Update / Microsoft Update、または構成済みの WSUS サーバーへの通信を許可してください。Arc への接続だけでは更新プログラムの取得は保証されません。

### サービスタグで制御する場合

IP アドレスベースで制御する場合は、[公式のサービスタグ要件](https://learn.microsoft.com/ja-jp/azure/azure-arc/servers/network-requirements#service-tags)も確認します。

- `AzureActiveDirectory`
- `AzureTrafficManager`
- `AzureResourceManager`
- `AzureArcInfrastructure`
- `Storage`
- `AzureFrontDoor.Frontend`（2026 年 4 月以降に必要）
- `WindowsAdminCenter`（Windows Admin Center を使用する場合）

`AzureArcInfrastructure` はリージョン別タグだけではグローバルコンポーネントの通信先を網羅できないため、**タグ全体の範囲**を許可してください。DNS で取得した一時点の IP アドレスだけを固定的に許可する構成は避け、[公開 IP 範囲とサービスタグ](https://www.microsoft.com/download/details.aspx?id=56519)の更新を反映してください。

> [!NOTE]
> 上記の一覧は Azure Arc gateway を使用しない接続を前提としています。通信先を集約する場合は、[Azure Arc gateway の公式要件](https://learn.microsoft.com/ja-jp/azure/azure-arc/servers/arc-gateway#confirm-access-to-required-urls)を確認してください。Defender や Windows Update など、引き続き個別の許可が必要なサービスもあります。

### 接続の確認

モジュール 2 でエージェントをインストールした後、管理者権限の PowerShell で[公式の接続診断コマンド](https://learn.microsoft.com/ja-jp/azure/azure-arc/servers/azcmagent-check)を実行します。接続前に検証する場合は、登録予定のリージョンを指定します。

```powershell
& "$env:ProgramFiles\AzureConnectedMachineAgent\azcmagent.exe" check --location "japaneast"
```

接続済みの場合は、設定済みのリージョンを使用して確認できます。

```powershell
& "$env:ProgramFiles\AzureConnectedMachineAgent\azcmagent.exe" check
```

必要な通信先の到達性と、プロキシやプライベートエンドポイントの利用状況を確認し、接続に失敗した項目があれば解消してください。Private Link を使用する場合は `--enable-pls-check` を付けて名前解決先も確認します。

> [!TIP]
> エージェントのインストール前に行う簡易確認には、以下のスクリプトも使用できます。
> - Windows PowerShell: [Test-ArcServersNetwork.ps1](../assets/Test-ArcServersNetwork.ps1)
> - Linux Bash: [test-arc-servers-network.sh](../assets/test-arc-servers-network.sh)
>
> これらは固定のサンプル FQDN を検査する補助ツールであり、最新の要件、リージョン別通信先、ワイルドカード配下の全通信先、TCP 80、各拡張機能の通信を網羅するものではありません。HTTP 応答が返ることはサービスの正常動作や認証成功を保証しないため、公式要件と `azcmagent check` を併用してください。

## タスク 6: PowerShell 実行ポリシーの設定

1. スタートメニューを右クリックし、「**Windows PowerShell (管理者)**」を選択します。
2. 次のコマンドを実行して、PowerShell の実行ポリシーを変更します：

```powershell
Set-ExecutionPolicy -ExecutionPolicy Unrestricted -Force
```

## 次のステップ

これで環境のセットアップが完了しました。選択したオプション（Azure VM またはオンプレミスサーバー）に関わらず、次のモジュールでは、Azure Arc を使用してサーバーをオンボーディングします。

[モジュール 2: Azure Arc でのサーバーオンボーディング](./module02.md)に進みます。
