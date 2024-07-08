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

final class ProcessWrapper: AnyExecutor {

    /// Runs a process with the given URL and arguments asynchronously.
    /// - Parameters:
    ///   - url: The URL of the process to run.
    ///   - arguments: The arguments to pass to the process.
    /// - Returns: The output of the process as a string.
    /// - Throws: An error if the process fails to run.
    @MainActor
    func run(_ url: URL, arguments: [String]) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            self.run(
                url, arguments: arguments,
                completionHandler: { status, output in
                    switch status {
                    case .success(_):
                        let output = String(data: output, encoding: .utf8) ?? ""
                        continuation.resume(returning: output)
                    case .failure(let error):
                        continuation.resume(throwing: error)
                    }
                })
        }
    }

    /// Runs the specified tool as a child process, capturing `stdout`.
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

        var errorQ: Error? = nil
        var output = Data()

        let proc = Process()
        proc.executableURL = url
        proc.arguments = arguments
        proc.standardOutput = outputPipe
        group.enter()
        proc.terminationHandler = { _ in
            // This bounce to the main queue is important; read the comment near the
            // `run()` call to understand why.
            DispatchQueue.main.async {
                group.leave()
            }
        }

        // This runs the supplied block when all three events have completed (task
        // termination and the end of both I/O channels).
        //
        // - important: If the process was never launched, requesting its
        // termination status raises an Objective-C exception (ouch!).  So, we only
        // read `terminationStatus` if `errorQ` is `nil`.

        group.notify(queue: .main) {
            if let error = errorQ {
                completionHandler(.failure(error), output)
            } else {
                completionHandler(.success(proc.terminationStatus), output)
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
            // from the child’s `stdin`.  When that’s done, record any error and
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

    typealias CompletionHandler = (_ result: Result<Int32, Error>, _ output: Data) -> Void
}
