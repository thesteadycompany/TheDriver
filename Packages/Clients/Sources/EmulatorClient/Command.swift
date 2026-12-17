import Foundation

enum EmulatorCommand {
  case bootCompleted(serial: String)
  case startADBServer
  case listDevices
  case listAVDs
  case bootDevice(avdName: String)
  case shutdownDevice(serial: String)
  case installAPK(serial: String, apkPath: String)
  case resolveActivity(serial: String, packageName: String)
  case launchApp(serial: String, component: String)
  case runningAVDName(serial: String)
  case resolvePID(serial: String, packageName: String)
  case streamLogs(serial: String, pid: String)

  var executableName: String {
    switch self {
    case .listAVDs, .bootDevice:
      return "emulator"
    case .bootCompleted, .startADBServer, .listDevices, .shutdownDevice, .installAPK, .resolveActivity, .launchApp,
         .runningAVDName, .resolvePID, .streamLogs:
      return "adb"
    }
  }

  var arguments: [String] {
    switch self {
    case let .bootCompleted(serial):
      return ["-s", serial, "shell", "getprop", "sys.boot_completed"]
    case .startADBServer:
      return ["start-server"]
    case .listDevices:
      return ["devices", "-l"]
    case .listAVDs:
      return ["-list-avds"]
    case let .bootDevice(avdName):
      return ["-avd", avdName]
    case let .shutdownDevice(serial):
      return ["-s", serial, "emu", "kill"]
    case let .installAPK(serial, apkPath):
      return ["-s", serial, "install", "-r", apkPath]
    case let .resolveActivity(serial, packageName):
      return ["-s", serial, "shell", "cmd", "package", "resolve-activity", "--brief", packageName]
    case let .launchApp(serial, component):
      return ["-s", serial, "shell", "am", "start", "-W", "-n", "'\(component)'"]
    case let .runningAVDName(serial):
      return ["-s", serial, "emu", "avd", "name"]
    case let .resolvePID(serial, packageName):
      return ["-s", serial, "shell", "pidof", packageName]
    case let .streamLogs(serial, pid):
      return ["-s", serial, "logcat", "--pid=\(pid)", "-v", "threadtime"]
    }
  }
}
