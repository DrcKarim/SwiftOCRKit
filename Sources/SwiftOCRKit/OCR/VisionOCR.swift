//
//  VisionOCR.swift
//  SwiftOCRKit
//
//  Created by Karim Bouchaane on 06/02/2026.
//

import Vision
import CoreImage

public enum VisionOCR {

    // MARK: - CGImage

    /// Recognize text from a CGImage with default configuration
    public static func recognizeText(from cgImage: CGImage) async throws -> String {
        try await recognizeText(
            from: cgImage,
            configuration: VisionOCRConfiguration()
        )
    }

    /// Recognize text from a CGImage with custom configuration
    public static func recognizeText(
        from cgImage: CGImage,
        configuration: VisionOCRConfiguration
    ) async throws -> String {
        try await performOCR(
            handler: VNImageRequestHandler(cgImage: cgImage, options: [:]),
            configuration: configuration
        )
    }

    // MARK: - CIImage

    /// Recognize text from a CIImage with default configuration
    public static func recognizeText(from ciImage: CIImage) async throws -> String {
        try await recognizeText(
            from: ciImage,
            configuration: VisionOCRConfiguration()
        )
    }

    /// Recognize text from a CIImage with custom configuration
    public static func recognizeText(
        from ciImage: CIImage,
        configuration: VisionOCRConfiguration
    ) async throws -> String {
        try await performOCR(
            handler: VNImageRequestHandler(ciImage: ciImage, options: [:]),
            configuration: configuration
        )
    }

    // MARK: - OCR Processing

    private static func performOCR(
        handler: VNImageRequestHandler,
        configuration: VisionOCRConfiguration
    ) async throws -> String {

        try await withCheckedThrowingContinuation { continuation in

            var resumed = false

            let request = VNRecognizeTextRequest { request, error in
                guard !resumed else { return }
                resumed = true

                if let error = error {
                    continuation.resume(
                        throwing: VisionOCRError.visionError(error)
                    )
                    return
                }

                let observations =
                    request.results as? [VNRecognizedTextObservation] ?? []

                let text = observations
                    .compactMap { $0.topCandidates(1).first?.string }
                    .joined(separator: "\n")

                continuation.resume(returning: text)
            }

            request.recognitionLevel = configuration.recognitionLevel
            request.usesLanguageCorrection = configuration.usesLanguageCorrection
            request.minimumTextHeight = configuration.minimumTextHeight

            if !configuration.recognitionLanguages.isEmpty {
                request.recognitionLanguages =
                    configuration.recognitionLanguages
            }

            do {
                try handler.perform([request])
            } catch {
                guard !resumed else { return }
                resumed = true

                continuation.resume(
                    throwing: VisionOCRError.visionError(error)
                )
            }
        }
    }
}

// MARK: - UIImage Support

#if canImport(UIKit)

import UIKit

public extension VisionOCR {

    /// Recognize text from a UIImage with default configuration
    static func recognizeText(from image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else {
            throw VisionOCRError.invalidImage
        }

        return try await recognizeText(from: cgImage)
    }

    /// Recognize text from a UIImage with custom configuration
    static func recognizeText(
        from image: UIImage,
        configuration: VisionOCRConfiguration
    ) async throws -> String {

        guard let cgImage = image.cgImage else {
            throw VisionOCRError.invalidImage
        }

        return try await recognizeText(
            from: cgImage,
            configuration: configuration
        )
    }
}

#endif

// MARK: - NSImage Support

#if os(macOS) && !targetEnvironment(macCatalyst)

import AppKit

public extension VisionOCR {

    /// Recognize text from an NSImage with default configuration
    static func recognizeText(from image: NSImage) async throws -> String {

        var rect = CGRect(origin: .zero, size: image.size)

        guard let cgImage = image.cgImage(
            forProposedRect: &rect,
            context: nil,
            hints: nil
        ) else {
            throw VisionOCRError.invalidImage
        }

        return try await recognizeText(from: CIImage(cgImage: cgImage))
    }

    /// Recognize text from an NSImage with custom configuration
    static func recognizeText(
        from image: NSImage,
        configuration: VisionOCRConfiguration
    ) async throws -> String {

        var rect = CGRect(origin: .zero, size: image.size)

        guard let cgImage = image.cgImage(
            forProposedRect: &rect,
            context: nil,
            hints: nil
        ) else {
            throw VisionOCRError.invalidImage
        }

        return try await recognizeText(
            from: CIImage(cgImage: cgImage),
            configuration: configuration
        )
    }
}

#endif
