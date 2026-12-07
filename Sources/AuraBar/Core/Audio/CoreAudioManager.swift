import Foundation
import CoreAudio
import AudioToolbox
import Observation

/// 基于 CoreAudio 的系统音量与输出设备管理器（无需辅助功能权限）
@MainActor
@Observable
public final class CoreAudioManager {
    public private(set) var outputDevices: [AudioOutputDevice] = []
    public private(set) var defaultOutputDeviceID: AudioDeviceID = kAudioObjectUnknown
    public private(set) var volume: Float = 0.5
    public private(set) var isMuted: Bool = false
    public private(set) var canAdjustVolume: Bool = true

    /// 当音量由本应用或外部硬件键变化时触发，用于驱动水波物理效果
    public var onVolumeChanged: ((Float, Float) -> Void)?

    private let listenerQueue = DispatchQueue(label: "com.aurabar.coreaudio.listener", qos: .userInteractive)
    private var observedDeviceID: AudioDeviceID = kAudioObjectUnknown
    private var systemDevicesListener: AudioObjectPropertyListenerBlock?
    private var defaultDeviceListener: AudioObjectPropertyListenerBlock?
    private var deviceVolumeListener: AudioObjectPropertyListenerBlock?
    private var deviceMuteListener: AudioObjectPropertyListenerBlock?

    public init() {
        refreshAll(emitVolumeChange: false)
        installSystemListeners()
    }

    public func stop() {
        removeDeviceListeners()
        removeSystemListeners()
    }

    // MARK: - 公开控制接口

    public var currentOutputDevice: AudioOutputDevice? {
        outputDevices.first(where: { $0.id == defaultOutputDeviceID })
    }

    /// 刷新输出设备列表与当前音量状态
    public func refreshAll(emitVolumeChange: Bool = false) {
        let defaultID = Self.fetchDefaultOutputDeviceID()
        let devices = Self.fetchOutputDevices(defaultID: defaultID)
        let deviceChanged = defaultID != observedDeviceID

        self.defaultOutputDeviceID = defaultID
        self.outputDevices = devices

        if deviceChanged {
            installDeviceListeners(for: defaultID)
        }

        refreshVolumeState(emitChange: emitVolumeChange)
    }

    /// 切换系统默认音频输出设备
    @discardableResult
    public func setDefaultOutputDevice(_ deviceID: AudioDeviceID) -> Bool {
        var mutableID = deviceID
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectSetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            UInt32(MemoryLayout<AudioDeviceID>.size),
            &mutableID
        )
        if status == noErr {
            refreshAll(emitVolumeChange: false)
            return true
        }
        return false
    }

    /// 调整系统音量（delta 范围为 -1.0 ... 1.0）
    public func adjustVolume(by delta: Float) {
        let target = min(1.0, max(0.0, volume + delta))
        setVolume(target)
    }

    /// 设置绝对系统音量（0.0 ... 1.0）
    public func setVolume(_ newValue: Float) {
        let clamped = min(1.0, max(0.0, newValue))
        guard defaultOutputDeviceID != kAudioObjectUnknown else { return }

        let oldVolume = volume
        if clamped > 0.001 && isMuted {
            setMuted(false)
        }

        let success = Self.writeVolume(clamped, to: defaultOutputDeviceID)
        if success {
            self.volume = clamped
            self.canAdjustVolume = true
            onVolumeChanged?(oldVolume, clamped)
        } else {
            self.canAdjustVolume = false
        }
    }

    /// 切换静音状态
    public func toggleMute() {
        setMuted(!isMuted)
    }

    /// 设置静音状态
    public func setMuted(_ muted: Bool) {
        guard defaultOutputDeviceID != kAudioObjectUnknown else { return }
        var muteVal: UInt32 = muted ? 1 : 0
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(defaultOutputDeviceID, &address) {
            let status = AudioObjectSetPropertyData(
                defaultOutputDeviceID,
                &address,
                0,
                nil,
                UInt32(MemoryLayout<UInt32>.size),
                &muteVal
            )
            if status == noErr {
                self.isMuted = muted
                onVolumeChanged?(volume, muted ? 0 : volume)
            }
        }
    }

    // MARK: - 内部状态刷新

    private func refreshVolumeState(emitChange: Bool) {
        guard defaultOutputDeviceID != kAudioObjectUnknown else {
            self.canAdjustVolume = false
            return
        }

        let oldVolume = self.volume
        if let current = Self.readVolume(from: defaultOutputDeviceID) {
            self.volume = current
            self.canAdjustVolume = Self.isVolumeSettable(on: defaultOutputDeviceID)
        } else {
            self.canAdjustVolume = false
        }
        self.isMuted = Self.readMute(from: defaultOutputDeviceID) ?? false

        if emitChange && abs(self.volume - oldVolume) > 0.002 {
            onVolumeChanged?(oldVolume, self.volume)
        }
    }

    // MARK: - CoreAudio 监听器

    private func installSystemListeners() {
        let systemID = AudioObjectID(kAudioObjectSystemObject)

        var devicesAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let devicesBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor [weak self] in
                self?.refreshAll(emitVolumeChange: false)
            }
        }
        self.systemDevicesListener = devicesBlock
        AudioObjectAddPropertyListenerBlock(systemID, &devicesAddress, listenerQueue, devicesBlock)

        var defaultAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let defaultBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor [weak self] in
                self?.refreshAll(emitVolumeChange: true)
            }
        }
        self.defaultDeviceListener = defaultBlock
        AudioObjectAddPropertyListenerBlock(systemID, &defaultAddress, listenerQueue, defaultBlock)
    }

    private func removeSystemListeners() {
        let systemID = AudioObjectID(kAudioObjectSystemObject)
        if let devicesBlock = systemDevicesListener {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioHardwarePropertyDevices,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectRemovePropertyListenerBlock(systemID, &addr, listenerQueue, devicesBlock)
            systemDevicesListener = nil
        }
        if let defaultBlock = defaultDeviceListener {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectRemovePropertyListenerBlock(systemID, &addr, listenerQueue, defaultBlock)
            defaultDeviceListener = nil
        }
    }

    private func installDeviceListeners(for deviceID: AudioDeviceID) {
        removeDeviceListeners()
        guard deviceID != kAudioObjectUnknown else { return }
        observedDeviceID = deviceID

        var volumeAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        let volBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor [weak self] in
                self?.refreshVolumeState(emitChange: true)
            }
        }
        self.deviceVolumeListener = volBlock
        if AudioObjectHasProperty(deviceID, &volumeAddress) {
            AudioObjectAddPropertyListenerBlock(deviceID, &volumeAddress, listenerQueue, volBlock)
        } else {
            var scalarAddr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectAddPropertyListenerBlock(deviceID, &scalarAddr, listenerQueue, volBlock)
        }

        var muteAddress = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        let muteBlock: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
            Task { @MainActor [weak self] in
                self?.refreshVolumeState(emitChange: true)
            }
        }
        self.deviceMuteListener = muteBlock
        if AudioObjectHasProperty(deviceID, &muteAddress) {
            AudioObjectAddPropertyListenerBlock(deviceID, &muteAddress, listenerQueue, muteBlock)
        }
    }

    private func removeDeviceListeners() {
        let deviceID = observedDeviceID
        guard deviceID != kAudioObjectUnknown else { return }

        if let volBlock = deviceVolumeListener {
            var virtualAddr = AudioObjectPropertyAddress(
                mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectRemovePropertyListenerBlock(deviceID, &virtualAddr, listenerQueue, volBlock)

            var scalarAddr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectRemovePropertyListenerBlock(deviceID, &scalarAddr, listenerQueue, volBlock)
            deviceVolumeListener = nil
        }

        if let muteBlock = deviceMuteListener {
            var muteAddr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyMute,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            AudioObjectRemovePropertyListenerBlock(deviceID, &muteAddr, listenerQueue, muteBlock)
            deviceMuteListener = nil
        }

        observedDeviceID = kAudioObjectUnknown
    }

    // MARK: - 底层 CoreAudio 查询辅助

    private static func fetchDefaultOutputDeviceID() -> AudioDeviceID {
        var deviceID = kAudioObjectUnknown
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &size,
            &deviceID
        )
        return status == noErr ? deviceID : kAudioObjectUnknown
    }

    private static func fetchOutputDevices(defaultID: AudioDeviceID) -> [AudioOutputDevice] {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var dataSize: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &dataSize
        ) == noErr, dataSize > 0 else {
            return []
        }

        let count = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        var deviceIDs = Array(repeating: AudioDeviceID(kAudioObjectUnknown), count: count)
        guard AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &address,
            0,
            nil,
            &dataSize,
            &deviceIDs
        ) == noErr else {
            return []
        }

        return deviceIDs.compactMap { id -> AudioOutputDevice? in
            guard hasOutputChannels(deviceID: id) else { return nil }
            let name = fetchStringProperty(deviceID: id, selector: kAudioObjectPropertyName) ?? "未知输出设备"
            let uid = fetchStringProperty(deviceID: id, selector: kAudioDevicePropertyDeviceUID) ?? "\(id)"
            let transport = fetchUInt32Property(deviceID: id, selector: kAudioDevicePropertyTransportType) ?? 0
            return AudioOutputDevice(
                id: id,
                uid: uid,
                name: name,
                transportType: transport,
                isDefault: id == defaultID
            )
        }
        .sorted { lhs, rhs in
            if lhs.isDefault != rhs.isDefault { return lhs.isDefault }
            return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }

    private static func hasOutputChannels(deviceID: AudioDeviceID) -> Bool {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyStreamConfiguration,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(deviceID, &address, 0, nil, &size) == noErr,
              size > 0 else {
            return false
        }

        let raw = UnsafeMutableRawPointer.allocate(
            byteCount: Int(size),
            alignment: MemoryLayout<AudioBufferList>.alignment
        )
        defer { raw.deallocate() }

        guard AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, raw) == noErr else {
            return false
        }

        let bufferList = raw.bindMemory(to: AudioBufferList.self, capacity: 1)
        let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
        return buffers.reduce(0) { $0 + Int($1.mNumberChannels) } > 0
    }

    private static func fetchStringProperty(deviceID: AudioDeviceID, selector: AudioObjectPropertySelector) -> String? {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var cfStr: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &cfStr)
        guard status == noErr, let value = cfStr?.takeRetainedValue() else {
            return nil
        }
        return value as String
    }

    private static func fetchUInt32Property(deviceID: AudioDeviceID, selector: AudioObjectPropertySelector) -> UInt32? {
        var address = AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &value)
        return status == noErr ? value : nil
    }

    private static func readVolume(from deviceID: AudioDeviceID) -> Float? {
        var virtualAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(deviceID, &virtualAddress) {
            var vol: Float32 = 0
            var size = UInt32(MemoryLayout<Float32>.size)
            if AudioObjectGetPropertyData(deviceID, &virtualAddress, 0, nil, &size, &vol) == noErr {
                return vol
            }
        }

        for element: UInt32 in [kAudioObjectPropertyElementMain, 1, 2] {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: element
            )
            if AudioObjectHasProperty(deviceID, &addr) {
                var vol: Float32 = 0
                var size = UInt32(MemoryLayout<Float32>.size)
                if AudioObjectGetPropertyData(deviceID, &addr, 0, nil, &size, &vol) == noErr {
                    return vol
                }
            }
        }
        return nil
    }

    private static func isVolumeSettable(on deviceID: AudioDeviceID) -> Bool {
        var virtualAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(deviceID, &virtualAddress) {
            var settable: DarwinBoolean = false
            if AudioObjectIsPropertySettable(deviceID, &virtualAddress, &settable) == noErr && settable.boolValue {
                return true
            }
        }

        for element: UInt32 in [kAudioObjectPropertyElementMain, 1, 2] {
            var addr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: element
            )
            if AudioObjectHasProperty(deviceID, &addr) {
                var settable: DarwinBoolean = false
                if AudioObjectIsPropertySettable(deviceID, &addr, &settable) == noErr && settable.boolValue {
                    return true
                }
            }
        }
        return false
    }

    private static func writeVolume(_ volume: Float, to deviceID: AudioDeviceID) -> Bool {
        var vol = Float32(volume)
        let size = UInt32(MemoryLayout<Float32>.size)

        var virtualAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(deviceID, &virtualAddress) {
            var settable: DarwinBoolean = false
            if AudioObjectIsPropertySettable(deviceID, &virtualAddress, &settable) == noErr,
               settable.boolValue,
               AudioObjectSetPropertyData(deviceID, &virtualAddress, 0, nil, size, &vol) == noErr {
                return true
            }
        }

        var mainAddr = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyVolumeScalar,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        if AudioObjectHasProperty(deviceID, &mainAddr) {
            var settable: DarwinBoolean = false
            if AudioObjectIsPropertySettable(deviceID, &mainAddr, &settable) == noErr,
               settable.boolValue,
               AudioObjectSetPropertyData(deviceID, &mainAddr, 0, nil, size, &vol) == noErr {
                return true
            }
        }

        // 回退分别设置左右声道
        var wroteAny = false
        for channel: UInt32 in [1, 2] {
            var channelAddr = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyVolumeScalar,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: channel
            )
            if AudioObjectHasProperty(deviceID, &channelAddr) {
                var settable: DarwinBoolean = false
                if AudioObjectIsPropertySettable(deviceID, &channelAddr, &settable) == noErr,
                   settable.boolValue,
                   AudioObjectSetPropertyData(deviceID, &channelAddr, 0, nil, size, &vol) == noErr {
                    wroteAny = true
                }
            }
        }
        return wroteAny
    }

    private static func readMute(from deviceID: AudioDeviceID) -> Bool? {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioDevicePropertyMute,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain
        )
        guard AudioObjectHasProperty(deviceID, &address) else { return nil }
        var muteVal: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        let status = AudioObjectGetPropertyData(deviceID, &address, 0, nil, &size, &muteVal)
        return status == noErr ? (muteVal != 0) : nil
    }
}
