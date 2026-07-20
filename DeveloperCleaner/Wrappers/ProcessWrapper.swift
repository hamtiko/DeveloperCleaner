//
//  ProcessWrapper.swift
//  SimpleCleaner
//
//  Created by Tigran Hambardzumyan on 2022-10-25.
//

import Foundation

protocol AnyExecutor: Sendable {
    func run(_ url: URL, arguments: [String]) async throws -> String
}

/// The error thrown when a child process terminates with a non-zero exit status.
///
/// Command-line tools like `xcrun simctl` report failures through their exit
/// status and by writing a human-readable message to `stderr`, so both are
/// captured here to let callers surface a meaningful message.
struct ProcessExecutionError: Error, Equatable {
    /// The process's termination (exit) status. Always non-zero.
    let terminationStatus: Int32
    /// Text captured from the process's `stderr`.
    let standardError: String
    /// Text captured from the process's `stdout`.
    let standardOutput: String
}

extension ProcessExecutionError: LocalizedError {
    var errorDescription: String? {
        let message = standardError.trimmingCharacters(in: .whitespacesAndNewlines)
        guard message.isEmpty else { return message }
        return "The command failed with exit code \(terminationStatus)."
    }
}

final class ProcessWrapper: AnyExecutor {

    /// Runs a process with the given URL and arguments asynchronously.
    /// - Parameters:
    ///   - url: The URL of the process to run.
    ///   - arguments: The arguments to pass to the process.
    /// - Returns: The `stdout` output of the process as a string.
    /// - Throws: A ``ProcessExecutionError`` if the process terminates with a non-zero
    ///   exit status, or the underlying error if the process fails to launch.
    @MainActor
    func run(_ url: URL, arguments: [String]) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            self.run(
                url, arguments: arguments,
                completionHandler: { result, output, errorOutput in
                    switch result {
                    case .success(let status):
                        let standardOutput = String(data: output, encoding: .utf8) ?? ""
                        guard status == 0 else {
                            let standardError = String(data: errorOutput, encoding: .utf8) ?? ""
                            continuation.resume(
                                throwing: ProcessExecutionError(
                                    terminationStatus: status,
                                    standardError: standardError,
                                    standardOutput: standardOutput
                                )
                            )
                            return
                        }
                        continuation.resume(returning: standardOutput)
                    case .failure(let error):
                        continuation.resume(throwing: error)
                    }
                })
        }
    }

    /// Runs the specified tool as a child process, capturing `stdout` and `stderr`.
    ///
    /// - Parameters:
    ///   - url: The url of tool to run.
    ///   - arguments: The command-line arguments to pass to that tool; defaults to the empty array.
    ///   - completionHandler: Called on the main queue when the tool has terminated.
    @MainActor
    func run(_ url: URL, arguments: [String] = [], completionHandler: @escaping CompletionHandler) {
        // This precondition is important; read the comment near the `run()` call to
        // understand why.
        dispatchPrecondition(condition: .onQueue(.main))

        let group = DispatchGroup()
        let outputPipe = Pipe()
        let errorPipe = Pipe()

        var errorQ: Error? = nil
        var output = Data()
        var errorOutput = Data()

        let proc = Process()
        proc.executableURL = url
        proc.arguments = arguments
        proc.standardOutput = outputPipe
        proc.standardError = errorPipe
        group.enter()
        proc.terminationHandler = { _ in
            // This bounce to the main queue is important; read the comment near the
            // `run()` call to understand why.
            DispatchQueue.main.async {
                group.leave()
            }
        }

        // This runs the supplied block when all events have completed (task
        // termination and the end of both I/O channels).
        //
        // - important: If the process was never launched, requesting its
        // termination status raises an Objective-C exception (ouch!).  So, we only
        // read `terminationStatus` if `errorQ` is `nil`.

        group.notify(queue: .main) {
            if let error = errorQ {
                completionHandler(.failure(error), output, errorOutput)
            } else {
                completionHandler(.success(proc.terminationStatus), output, errorOutput)
            }
        }

        do {
            func posixErr(_ error: Int32) -> Error {
                NSError(domain: NSPOSIXErrorDomain, code: Int(error), userInfo: nil)
            }

            // Actually run the process.

            try proc.run()

            // At this point the termination handler could run and leave the group
            // before we have a chance to enter the group for each of the I/O
            // handlers.  I avoid this problem by having the termination handler
            // dispatch to the main thread.  We are running on the main thread, so
            // the termination handler can’t run until we return, at which point we
            // have already entered the group for each of the I/O handlers.
            //
            // An alternative design would be to enter the group at the top of this
            // block and then leave it in the error hander.  I decided on this
            // design because it has the added benefit of all my code running on the
            // main queue and thus I can access shared mutable state, like `errorQ`,
            // without worrying about thread safety.

            // Enter the group and then set up a Dispatch I/O channel to read data
            // from the child’s `stdout`.  When that’s done, record any error and
            // leave the group.

            group.enter()
            let readIO = DispatchIO(
                type: .stream,
                fileDescriptor: outputPipe.fileHandleForReading.fileDescriptor,
                queue: .main
            ) { _ in
                try! outputPipe.fileHandleForReading.close()
            }
            readIO.read(offset: 0, length: .max, queue: .main) { isDone, chunkQ, error in
                output.append(contentsOf: chunkQ ?? .empty)
                if isDone || error != 0 {
                    readIO.close()
                    if errorQ == nil && error != 0 { errorQ = posixErr(error) }
                    group.leave()
                }
            }

            // Do the same for the child’s `stderr`, which is where command-line
            // tools write their error messages.

            group.enter()
            let errorReadIO = DispatchIO(
                type: .stream,
                fileDescriptor: errorPipe.fileHandleForReading.fileDescriptor,
                queue: .main
            ) { _ in
                try! errorPipe.fileHandleForReading.close()
            }
            errorReadIO.read(offset: 0, length: .max, queue: .main) { isDone, chunkQ, error in
                errorOutput.append(contentsOf: chunkQ ?? .empty)
                if isDone || error != 0 {
                    errorReadIO.close()
                    if errorQ == nil && error != 0 { errorQ = posixErr(error) }
                    group.leave()
                }
            }
        } catch {
            // If the `run()` call threw, we set the error
            // and manually call the termination handler.  Note that we’ve only
            // entered the group once at this point, so the single leave done by the
            // termination handler is enough to run the notify block and call the
            // client’s completion handler.
            errorQ = error
            proc.terminationHandler!(proc)
        }
    }

    /// Called when the tool has terminated.
    ///
    /// This must be run on the main queue.
    ///
    /// - Parameters:
    ///   - result: Either the tool’s termination status or, if something went
    ///   wrong, an error indicating what that was.
    ///   - output: Data captured from the tool’s `stdout`.
    ///   - errorOutput: Data captured from the tool’s `stderr`.
    typealias CompletionHandler = (_ result: Result<Int32, Error>, _ output: Data, _ errorOutput: Data) -> Void
}
