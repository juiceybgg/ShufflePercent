// Workshop maps installed on this PC. INSTALL.cmd regenerates this file from the Steam workshop
// folder each time it builds; this default (no maps) is only used if that scan finds nothing.

TArray<FString> SpWorkshopKeys()
{
    TArray<FString> Keys;
    return Keys;
}

// Display name for a workshop map key; returns the input unchanged when it is not a workshop map.
FString SpWorkshopName(FString Key)
{
    return Key;
}
