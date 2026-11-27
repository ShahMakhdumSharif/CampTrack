import SwiftUI
@preconcurrency import AVFoundation

struct QRScannerView: UIViewControllerRepresentable {
    var onCodeScanned: (String) -> Void
    var onError: (String) -> Void

    func makeUIViewController(context: Context) -> ScannerViewController {
        let controller = ScannerViewController()
        controller.onCodeScanned = onCodeScanned
        controller.onError = onError
        return controller
    }

    func updateUIViewController(_ uiViewController: ScannerViewController, context: Context) {}

    final class ScannerViewController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
        var onCodeScanned: ((String) -> Void)?
        var onError: ((String) -> Void)?

        private let captureSession = AVCaptureSession()
        private var previewLayer: AVCaptureVideoPreviewLayer?
        private var didScan = false

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .black
            configureSession()
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            previewLayer?.frame = view.layer.bounds
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            didScan = false
            if !captureSession.isRunning {
                DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                    self?.captureSession.startRunning()
                }
            }
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            if captureSession.isRunning {
                DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                    self?.captureSession.stopRunning()
                }
            }
        }

        private func configureSession() {
            guard let videoDevice = AVCaptureDevice.default(for: .video) else {
                onError?("Camera unavailable on this device. Use manual code entry below.")
                return
            }

            do {
                let videoInput = try AVCaptureDeviceInput(device: videoDevice)
                guard captureSession.canAddInput(videoInput) else {
                    onError?("Unable to access camera input.")
                    return
                }
                captureSession.addInput(videoInput)

                let metadataOutput = AVCaptureMetadataOutput()
                guard captureSession.canAddOutput(metadataOutput) else {
                    onError?("Unable to configure QR metadata output.")
                    return
                }
                captureSession.addOutput(metadataOutput)
                metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
                metadataOutput.metadataObjectTypes = [.qr]

                let preview = AVCaptureVideoPreviewLayer(session: captureSession)
                preview.videoGravity = .resizeAspectFill
                preview.frame = view.layer.bounds
                view.layer.addSublayer(preview)
                self.previewLayer = preview
            } catch {
                onError?(error.localizedDescription)
            }
        }

        nonisolated func metadataOutput(
            _ output: AVCaptureMetadataOutput,
            didOutput metadataObjects: [AVMetadataObject],
            from connection: AVCaptureConnection
        ) {
            guard let readable = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
                  let stringValue = readable.stringValue else { return }

            Task { @MainActor [weak self] in
                guard let self, !self.didScan else { return }
                self.didScan = true
                self.captureSession.stopRunning()
                self.onCodeScanned?(stringValue)
            }
        }
    }
}
