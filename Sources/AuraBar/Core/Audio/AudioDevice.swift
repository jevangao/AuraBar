import Foundation
import CoreAudio

/// 音频输出设备模型
public struct AudioOutputDevice: Identifiable, Hashable, Sendable {
    public let id: AudioDeviceID
    public let uid: String
    public let name: String
    public let transportType: UInt32
    public let isDefault: Bool

    public init(
        id: AudioDeviceID,
        uid: String,
        name: String,
        transportType: UInt32,
        isDefault: Bool
    ) {
        self.id = id
        self.uid = uid
        self.name = name
        self.transportType = transportType
        self.isDefault = isDefault
    }

    /// 根据 CoreAudio 传输类型和设备名推导合适的 SF Symbol 图标
    public var symbolName: String {
        let lowered = name.lowercased()
        if lowered.contains("airpods max") {
            return "airpodsmax"
        }
        if lowered.contains("airpods pro") {
            return "airpodspro"
        }
        if lowered.contains("airpods") {
            return "airpods"
        }
        if lowered.contains("homepod") {
            return "homepodmini"
        }

        switch transportType {
        case kAudioDeviceTransportTypeBuiltIn:
            if lowered.contains("headphone") || lowered.contains("耳机") {
                return "headphones"
            }
            return "laptopcomputer"
        case kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE:
            return "headphones"
        case kAudioDeviceTransportTypeAirPlay:
            return "airplayaudio"
        case kAudioDeviceTransportTypeHDMI, kAudioDeviceTransportTypeDisplayPort:
            return "display"
        case kAudioDeviceTransportTypeUSB:
            return "hifispeaker"
        case kAudioDeviceTransportTypeVirtual, kAudioDeviceTransportTypeAggregate:
            return "waveform.path.ecg"
        default:
            return "speaker.wave.2"
        }
    }
}
