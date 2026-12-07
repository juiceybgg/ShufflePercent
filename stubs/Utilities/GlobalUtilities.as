// Compile-time stand-in for the game's Utilities/GlobalUtilities.as (dropped again by merge.py;
// calls resolve to the real function by name + signature).
bool IsBSideLevel(const FString& LevelName)
{
    return false;
}

// The player's save (personal bests etc.); real function lives in the same game module.
UNewSaveGame GetSaveGameObject()
{
    return nullptr;
}

// True while the game's pause menu is open (same game module).
bool IsInPauseMenu()
{
    return false;
}
