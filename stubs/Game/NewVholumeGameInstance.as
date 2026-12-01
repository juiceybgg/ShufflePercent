// STAND-IN for the game's own Game/NewVholumeGameInstance.as - compile-time only.
// Declares just the members mods use. merge.py drops this module (the stock cache already
// has the real one); mod references resolve to the real class/members by name at load.
// Names, types and const-ness must match the real class exactly (checked against the stock cache).

UCLASS()
class UNewVholumeGameInstance : UVholumeGameInstance
{
    // Written by Game.MapStats::RecordCompletion on every IL completion (racetrack laps included).
    UPROPERTY()
    float64 LastCompletionStatTime;

    UPROPERTY()
    FString LastCompletionStatMap;

    // Final IL time, written by EndTimer just before RecordCompletion.
    UPROPERTY()
    FTimespan LastLevelTimer;

    // True on lap maps (racetrack): the finish trigger calls EndTimer on every lap.
    UPROPERTY()
    bool bIsLapMode;

    // Live IL clock as the HUD shows it.
    UFUNCTION(BlueprintPure)
    FTimespan GetTimer() const { return FTimespan(); }

    UFUNCTION(BlueprintPure)
    bool IsRunClockActive() const { return false; }

    UFUNCTION()
    void PauseTimer() {}

    UFUNCTION()
    void ResumeTimer() {}
}
