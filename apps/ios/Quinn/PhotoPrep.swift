// SPDX-License-Identifier: Apache-2.0 OR MIT

import UIKit

let photoMaxDimension: CGFloat = 1280
let photoJPEGQuality: CGFloat = 0.72

/// Turns a camera or library picture into a small JPEG for sending.
func preparedPhotoJPEG(
    from image: UIImage,
    maxDimension: CGFloat = photoMaxDimension,
    quality: CGFloat = photoJPEGQuality
) -> Data? {
    let upright = uprightImage(image)
    let fitted = resizedImage(upright, maxDimension: maxDimension)
    return fitted.jpegData(compressionQuality: quality)
}

func photoImage(from jpeg: Data) -> UIImage? {
    UIImage(data: jpeg)
}

func uprightImage(_ image: UIImage) -> UIImage {
    if image.imageOrientation == .up {
        return image
    }
    let renderer = UIGraphicsImageRenderer(size: image.size)
    return renderer.image { _ in
        image.draw(in: CGRect(origin: .zero, size: image.size))
    }
}

func resizedImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
    let size = image.size
    let longest = max(size.width, size.height)
    guard longest > maxDimension, longest > 0 else {
        return image
    }
    let scale = maxDimension / longest
    let newSize = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
    let renderer = UIGraphicsImageRenderer(size: newSize)
    return renderer.image { _ in
        image.draw(in: CGRect(origin: .zero, size: newSize))
    }
}
