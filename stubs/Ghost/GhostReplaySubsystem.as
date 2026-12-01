// STAND-IN for the game's own Ghost/GhostReplaySubsystem.as - compile-time only (dropped by merge.py; the real
// class and function are used at runtime, matched by name + signature).
// Shuffle% only reads the exact saved personal best (the time in the local ghost file's name).
UCLASS()
class UGhostReplaySubsystem : UScriptWorldSubsystem
{
    // Exact best time in seconds for a level folder name (e.g. "Gold_racetrack", "ws_1234"), or a negative number if none.
    UFUNCTION()
    float64 GetSavedBestSecondsOrNegative(const FString& LevelName, bool bFlagA, bool bFlagB)
    {
        return -1.0;
    }
}

UGhostReplaySubsystem GetGhostReplaySubsystem()
{
    return nullptr;
}
