import Foundation
import CoreImage
import Accelerate

actor SimilarityDetector {
    
    private let context = CIContext()
    
    /// Compute perceptual hash for an image
    func computePHash(_ image: CGImage) -> UInt64 {
        // 1. Resize to 32x32 grayscale
        guard let resized = resizeToGrayscale(image, size: 32) else {
            return 0
        }
        
        // 2. Compute DCT
        let dct = computeDCT(resized)
        
        // 3. Extract low frequency 8x8
        let lowFreq = extractLowFrequency(dct, size: 8)
        
        // 4. Calculate median
        let median = calculateMedian(lowFreq)
        
        // 5. Generate 64-bit hash
        var hash: UInt64 = 0
        for (index, value) in lowFreq.enumerated() {
            if value > median {
                hash |= (1 << index)
            }
        }
        
        return hash
    }
    
    /// Calculate Hamming distance between two hashes
    func hammingDistance(_ hash1: UInt64, _ hash2: UInt64) -> Int {
        let xor = hash1 ^ hash2
        return xor.nonzeroBitCount
    }
    
    /// Check if two hashes are similar within threshold
    func isSimilar(_ hash1: UInt64, _ hash2: UInt64, threshold: Int) -> Bool {
        return hammingDistance(hash1, hash2) <= threshold
    }
    
    // MARK: - Private Helpers
    
    private func resizeToGrayscale(_ image: CGImage, size: Int) -> [Float]? {
        guard let ciImage = CIImage(cgImage: image) else { return nil }
        
        let extent = ciImage.extent
        let scaleX = Double(size) / extent.width
        let scaleY = Double(size) / extent.height
        let scale = min(scaleX, scaleY)
        
        let scaled = ciImage.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        
        let grayFilter = CIFilter(name: "CIPhotoEffectMono")!
        grayFilter.setValue(scaled, forKey: kCIInputImageKey)
        
        guard let grayOutput = grayFilter.outputImage else { return nil }
        
        var bitmap = [UInt8](repeating: 0, count: size * size)
        context.render(
            grayOutput,
            toBitmap: &bitmap,
            rowBytes: size,
            bounds: CGRect(x: 0, y: 0, width: size, height: size),
            format: .Luminance,
            colorSpace: CGColorSpaceCreateDeviceGray()
        )
        
        return bitmap.map { Float($0) }
    }
    
    private func computeDCT(_ input: [Float]) -> [Float] {
        let size = 32
        var output = [Float](repeating: 0, count: size * size)
        
        var temp = [Float](repeating: 0, count: size)
        var row = [Float](repeating: 0, count: size)
        
        for i in 0..<size {
            for j in 0..<size {
                row[j] = input[i * size + j]
            }
            
            // Simple 1D DCT approximation
            for k in 0..<size {
                var sum: Float = 0
                for n in 0..<size {
                    sum += row[n] * cos(Float(2 * n + 1) * Float(k) * .pi / Float(2 * size))
                }
                temp[k] = sum * (k == 0 ? 1.0 / sqrt(2.0) : 1.0)
            }
            
            for j in 0..<size {
                output[i * size + j] = temp[j]
            }
        }
        
        return output
    }
    
    private func extractLowFrequency(_ dct: [Float], size: Int) -> [Float] {
        var result = [Float]()
        for i in 0..<size {
            for j in 0..<size {
                if i + j < size {
                    result.append(dct[i * 32 + j])
                }
            }
        }
        return result
    }
    
    private func calculateMedian(_ values: [Float]) -> Float {
        let sorted = values.sorted()
        let mid = sorted.count / 2
        if sorted.count % 2 == 0 {
            return (sorted[mid - 1] + sorted[mid]) / 2
        }
        return sorted[mid]
    }
}
