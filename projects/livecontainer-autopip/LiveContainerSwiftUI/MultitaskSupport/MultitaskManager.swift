//
//  MultitaskManager.swift
//  LiveContainer
//
//  Created by s s on 2026/3/20.
//

enum MultitaskMode : Int {
    case virtualWindow = 0
    case nativeWindow = 1
}

@objc class MultitaskManager : NSObject {
    static private var usingMultitaskContainers : [String] = []
    
    @objc class func registerMultitaskContainer(container: String) {
        usingMultitaskContainers.append(container)
    }
    
    @objc class func unregisterMultitaskContainer(container: String) {
        usingMultitaskContainers.removeAll(where: { c in
            return c == container
        })
    }
    
    @objc class func isUsing(container: String) -> Bool {
        return usingMultitaskContainers.contains { c in
            return c == container
        }
    }
    
    @objc class func isMultitasking() -> Bool {
        return usingMultitaskContainers.count > 0
    }
}


import AVFoundation
import CoreMedia

@objc(PiPFrameFeeder)
public final class PiPFrameFeeder: NSObject {
    private let layer: AVSampleBufferDisplayLayer
    private var synchronizer: AVSampleBufferRenderSynchronizer?
    private var receiver: AVSampleBufferVideoRenderer.Receiver?

    @objc public init(layer: AVSampleBufferDisplayLayer) {
        self.layer = layer
        super.init()
        if #available(iOS 27.0, *) {
            let sync = AVSampleBufferRenderSynchronizer()
            let recv = sync.sampleBufferReceiver(adding: layer.sampleBufferRenderer)
            let now = CMClockGetTime(CMClockGetHostTimeClock())
            sync.delaysRateChangeUntilHasSufficientMediaData = false
            sync.setRate(1, time: now, atHostTime: now)
            self.synchronizer = sync
            self.receiver = recv
        }
    }

    @objc public func feedSampleBuffer(_ sample: CMSampleBuffer) {
        if #available(iOS 27.0, *), let receiver {
            let ready = CMReadySampleBuffer<CMSampleBuffer.DynamicContent>(unsafeBuffer: sample)
            switch receiver.enqueueImmediately(ready) {
            case let .cancelledDueToFlushRequiredToResume(error),
                 let .cancelledDueToError(error):
                print("PiPFrameFeeder flush: \(error)")
                receiver.flush()
                _ = receiver.enqueueImmediately(ready)
            default:
                break
            }
        } else {
            let renderer = layer.sampleBufferRenderer
            if renderer.status == .failed { renderer.flush() }
            renderer.enqueue(sample)
        }
    }
}
