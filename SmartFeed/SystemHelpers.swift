//
//  SystemHelpers.swift
//  SmartFeed
//
//  UIKit bridges: image picker, share sheet, PDF report rendering and the
//  local-notification manager.
//

import SwiftUI
import UIKit
import UserNotifications

// MARK: - Image picker (photo library / camera)

struct ImagePicker: UIViewControllerRepresentable {
    @Environment(\.presentationMode) private var presentationMode
    var sourceType: UIImagePickerController.SourceType = .photoLibrary
    var onPick: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(sourceType) ? sourceType : .photoLibrary
        return picker
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.editedImage] as? UIImage ?? info[.originalImage] as? UIImage {
                parent.onPick(image)
            }
            parent.presentationMode.wrappedValue.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

extension UIImage {
    /// Down-scale + JPEG encode so persisted photos stay small.
    func compressedData(maxDimension: CGFloat = 900, quality: CGFloat = 0.6) -> Data? {
        let scale = min(1, maxDimension / max(size.width, size.height))
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resized = renderer.image { _ in draw(in: CGRect(origin: .zero, size: newSize)) }
        return resized.jpegData(compressionQuality: quality)
    }
}

// MARK: - Share sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - PDF report builder

enum PDFReportBuilder {
    static func build(title: String, sections: [(String, [String])]) -> URL? {
        let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842) // A4 @72dpi
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("SmartFeed-Report.pdf")

        let accent = UIColor(hex: "#EAB308")
        let brown = UIColor(hex: "#92400E")

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = 48
                let margin: CGFloat = 40

                // Header band
                accent.setFill()
                UIBezierPath(rect: CGRect(x: 0, y: 0, width: pageRect.width, height: 90)).fill()
                let titleAttr: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 26, weight: .heavy),
                    .foregroundColor: brown
                ]
                (title as NSString).draw(at: CGPoint(x: margin, y: 30), withAttributes: titleAttr)
                y = 120

                let headAttr: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 16, weight: .bold),
                    .foregroundColor: brown
                ]
                let bodyAttr: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 12, weight: .regular),
                    .foregroundColor: UIColor.darkGray
                ]

                let dateStr = "Generated \(Fmt.dateTime(Date()))"
                (dateStr as NSString).draw(at: CGPoint(x: margin, y: 98), withAttributes: bodyAttr)

                for (header, lines) in sections {
                    if y > pageRect.height - 80 { ctx.beginPage(); y = 48 }
                    (header as NSString).draw(at: CGPoint(x: margin, y: y), withAttributes: headAttr)
                    y += 24
                    for line in lines {
                        if y > pageRect.height - 60 { ctx.beginPage(); y = 48 }
                        ("•  " + line as NSString).draw(at: CGPoint(x: margin + 8, y: y), withAttributes: bodyAttr)
                        y += 18
                    }
                    y += 14
                }
            }
            return url
        } catch {
            print("PDF error: \(error)")
            return nil
        }
    }
}

// MARK: - Notification manager

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()
    @Published var authorized = false

    func requestAuthorization(completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.authorized = granted
                completion?(granted)
            }
        }
    }

    func refreshAuthStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorized = settings.authorizationStatus == .authorized
            }
        }
    }

    /// Schedule a daily repeating reminder at a given hour/minute.
    func scheduleDaily(id: String, title: String, body: String, hour: Int, minute: Int) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    func cancel(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    /// Fire a one-off test notification a few seconds out so the user sees it work.
    func sendTest() {
        let content = UNMutableNotificationContent()
        content.title = "SmartFeed"
        content.body = "Notifications are working. We'll remind you to care for your flock."
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "test-\(UUID().uuidString)", content: content, trigger: trigger))
    }
}
