import Foundation

// Shared date formatters used across screen files.
let bbShortDate: DateFormatter = {
    let f = DateFormatter(); f.dateStyle = .medium; return f
}()

let bbShortDateTime: DateFormatter = {
    let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; return f
}()
