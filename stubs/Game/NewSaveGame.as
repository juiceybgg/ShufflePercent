// STAND-IN for the game's own Game/NewSaveGame.as - compile-time only (dropped by merge.py; the real
// class is used at runtime). Only the member Shuffle% reads is declared: the game's personal bests.
UCLASS()
class UNewSaveGame : USaveGame
{
    // Level name (e.g. "Gold_racetrack") -> best IL time.
    UPROPERTY()
    TMap<FName, FTimespan> BestTimes;
}
