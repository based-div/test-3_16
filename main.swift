import Cocoa
import Virtualization

class VMViewController: NSViewController {
    var virtualMachine: VZVirtualMachine?
    
    override func loadView() {
        view = NSView()
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.black.cgColor
    }
    
    override func viewDidAppear() {
        super.viewDidAppear()
        Task { @MainActor in
            do {
                try await startVirtualMachine()
            } catch {
                print("VM起動失敗: \(error)")
            }
        }
    }
    
    func startVirtualMachine() async throws {
        // 1. 事前に用意したmacOSのrestore image（またはインストール済みディスクイメージ）
        let restoreImageURL = URL(fileURLWithPath: "/path/to/restore-image.ipsw")  // または最新をダウンロード
        
        let restoreImage = try await VZMacOSRestoreImage.contentsOf(url: restoreImageURL)
        
        // 2. 仮想マシンの構成を作成
        let configuration = VZVirtualMachineConfiguration()
        
        // CPU / メモリ
        configuration.cpuCount = 4
        configuration.memorySize = 4 * 1024 * 1024 * 1024  // 4GB
        
        // プラットフォーム（macOS専用）
        let platform = VZMacPlatformConfiguration()
        platform.machineIdentifier = VZMacMachineIdentifier()  // 新規 or 保存したもの
        platform.auxiliaryStorage = try VZMacAuxiliaryStorage(creatingStorageAt: auxiliaryStorageURL(), hardwareModel: restoreImage.mostFeaturefulSupportedMacHardwareModel)
        configuration.platform = platform
        
        // ブートローダー
        configuration.bootLoader = VZMacOSBootLoader()
        
        // ディスプレイ
        let graphicsDevice = VZMacGraphicsDeviceConfiguration()
        configuration.graphicsDevices = [graphicsDevice]
        
        // キーボード・マウス・トラックパッド
        configuration.pointingDevices = [VZUSBScreenCoordinatePointingDeviceConfiguration()]
        configuration.keyboards = [VZUSBKeyboardConfiguration()]
        
        // ストレージ（空のディスクイメージを用意）
        let diskAttachment = try VZDiskImageStorageDeviceAttachment(url: diskImageURL(), readOnly: false)
        let blockDevice = VZVirtioBlockDeviceConfiguration(attachment: diskAttachment)
        configuration.storageDevices = [blockDevice]
        
        // ネットワーク（オプション）
        let network = VZVirtioNetworkDeviceConfiguration()
        network.attachment = VZNATNetworkDeviceAttachment()
        configuration.networkDevices = [network]
        
        // 3. 仮想マシン作成 & 起動
        let vm = try VZVirtualMachine(configuration: configuration)
        virtualMachine = vm
        
        // ビューに接続（仮想ディスプレイ表示）
        let machineView = VZVirtualMachineView()
        machineView.virtualMachine = vm
        machineView.capturesSystemKeys = true
        view.addSubview(machineView)
        machineView.frame = view.bounds
        machineView.autoresizingMask = [.width, .height]
        
        // 起動！
        try await vm.start()
        print("仮想macOSが起動しました！")
    }
    
    // ヘルパー関数（実際のパスに置き換えて）
    func diskImageURL() -> URL { ... }
    func auxiliaryStorageURL() -> URL { ... }
}
