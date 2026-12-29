import Foundation

@main
struct JumpRunChecks {
    static func main() {
        var run = JumpRun()
        precondition(!run.isActive)
        precondition(run.start())
        precondition(!run.start())
        precondition(run.automaticOutcome(isGrounded: true) == nil)
        precondition(run.registerJump())
        precondition(!run.registerJump())
        run.observe(height: 300, reachedEscapeSpeed: false)
        run.observe(height: 100, reachedEscapeSpeed: true)
        precondition(run.maxHeight == 300)
        precondition(run.automaticOutcome(isGrounded: true) == .landed)
        precondition(run.finish(.landed) == .init(maxHeight: 300, reachedEscapeSpeed: true, outcome: .landed))
        precondition(run.finish(.endedByPlayer) == nil)

        var interrupted = JumpRun()
        precondition(interrupted.start())
        interrupted.cancel()
        precondition(!interrupted.isActive)
        precondition(interrupted.finish(.missedTap) == nil)

        var target = JumpRun()
        precondition(target.start())
        precondition(target.registerJump())
        target.observe(height: .nan, reachedEscapeSpeed: false)
        precondition(target.maxHeight == 0)
        target.observe(height: 10_000, reachedEscapeSpeed: false)
        precondition(target.automaticOutcome(isGrounded: false) == .targetReached)

        var missed = JumpRun()
        precondition(missed.start())
        precondition(missed.finish(.missedTap) == .init(maxHeight: 0, reachedEscapeSpeed: false, outcome: .missedTap))
        print("JumpRun lifecycle checks passed")
    }
}
