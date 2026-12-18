// SPDX-License-Identifier: Apache-2.0 OR MIT

import SwiftUI
import UIKit

/// Opens the system camera. The picture is not kept and is not sent anywhere.
struct CameraCapture: UIViewControllerRepresentable {
    var onDone: (Bool) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_: UIImagePickerController, context _: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onDone: onDone)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onDone: (Bool) -> Void

        init(onDone: @escaping (Bool) -> Void) {
            self.onDone = onDone
        }

        func imagePickerController(
            _: UIImagePickerController,
            didFinishPickingMediaWithInfo _: [UIImagePickerController.InfoKey: Any]
        ) {
            onDone(true)
        }

        func imagePickerControllerDidCancel(_: UIImagePickerController) {
            onDone(false)
        }
    }
}
