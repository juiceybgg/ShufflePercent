// STAND-IN for the game's own Gameplay/NewParkourCharacter.as - compile-time only (dropped by merge.py; the real
// class is used at runtime, matched by name). Declares only the pause calls the F8 splits panel uses.
UCLASS()
class ANewParkourCharacter : ACharacter
{
    // The game's own pause (halts the IL timer and the world), without opening the pause menu.
    UFUNCTION()
    void PauseGameInternal() {}

    UFUNCTION()
    void ResumeGameInternal() {}

    UFUNCTION()
    bool IsGamePaused() { return false; }

    // The game's own "back to the start" for a new run: clears the finished state, resets the timer and lap
    // count (what racetrack's loop does after every lap). Used before leaving racetrack so the next map does
    // not inherit a finished level and open its leaderboard.
    UFUNCTION()
    void BeginNewRunFromStart() {}
}
