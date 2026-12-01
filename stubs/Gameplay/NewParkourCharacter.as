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
}
