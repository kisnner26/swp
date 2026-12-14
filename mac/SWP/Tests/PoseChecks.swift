import Foundation

enum PoseChecks {
    static func run() {
        for step in 0...200 {
            let pose = DevicePose(CGFloat(step) / 100)
            precondition(pose.right == 0 || pose.left == 1)
            precondition(pose.tray == 0 || pose.right == 1)
            precondition(pose.insert == 0 || (pose.layFlat == 1 && pose.tray == 1))
            precondition(pose.lid == 0 || pose.insert == 1)
        }
        precondition(DevicePose(0).left == 0 && DevicePose(2).lid == 1)
    }
}
