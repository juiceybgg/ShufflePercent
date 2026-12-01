// SHUFFLE% - extra game modes for VHOLUME (native AngelScript, merged into the game's script cache).
// Modes: SHUFFLE% (random run), CHALLENGE (beat target times), PLAYLIST (your own ordered lists).
// A level counts as finished when the game itself records a completion (UNewVholumeGameInstance
// LastCompletionStatTime / LastLevelTimer change); the next level then loads with the stock Gameplay::OpenLevel.
// The run timer adds finished levels' final IL times, time from reset attempts and the live IL clock.
// The game's timing is only read, never changed: no timer, ghost, session or leaderboard writes.

// Render-opacity marker that identifies our run-timer text block inside the game's HUD.
const float32 SHUFFLE_TEXT_MARKER = 0.997;

// ---- shared helpers ---------------------------------------------------------------------

FLinearColor SpWhite() { return FLinearColor(0.92, 0.92, 0.92, 1); }
FLinearColor SpGrey() { return FLinearColor(0.55, 0.55, 0.58, 1); }
FLinearColor SpGold() { return FLinearColor(1.0, 0.78, 0.2, 1); }
FLinearColor SpGreen() { return FLinearColor(0.35, 1.0, 0.45, 1); }
FLinearColor SpRed() { return FLinearColor(1.0, 0.42, 0.36, 1); }

const int SP_COLS = 4;
const int SP_ROWS = 22;
const float32 SP_ROW_Y = 96;
const float32 SP_ROW_H = 26;
const float32 SP_H = 740;

FString SpShort(FString Path)
{
    return Path.Replace("/Game/Levels/Gold/", "").Replace("/Game/Levels/DemoConapt/", "");
}

FString SpPretty(FString Path)
{
    FString W = SpWorkshopName(Path);
    if (W != Path)
        return W;
    return SpShort(Path).Replace("Gold_", "");
}

// The game's own saved personal-best IL for a level, in ms (0 = none / not a stock level).
int SpGameBestMs(FString Path)
{
    FString Name = SpShort(Path);
    // Exact best (millisecond precision) from the game's own local-ghost lookup.
    UGhostReplaySubsystem GS = GetGhostReplaySubsystem();
    if (GS != nullptr)
    {
        float64 Sec = GS.GetSavedBestSecondsOrNegative(Name, false, false);
        if (Sec < 0.0)
            Sec = GS.GetSavedBestSecondsOrNegative(Name, true, false);
        if (Sec < 0.0)
            Sec = GS.GetSavedBestSecondsOrNegative(Name, false, true);
        if (Sec < 0.0)
            Sec = GS.GetSavedBestSecondsOrNegative(Name, true, true);
        if (Sec > 0.0)
            return Math::FloorToInt(Sec * 1000.0 + 0.5);
    }
    // Fallback: the save's own list (rounded to 0.05 s).
    UNewSaveGame SG = GetSaveGameObject();
    if (SG == nullptr)
        return 0;
    FTimespan T;
    if (SG.BestTimes.Find(FName(SpShort(Path)), T))
        return Math::FloorToInt(T.GetTotalSeconds() * 1000.0 + 0.5);
    return 0;
}

// Loads a playlist entry: a normal level, or a workshop map ("ws_<id>") through the game's own workshop launch.
void SpOpen(FString Path)
{
    if (SpWorkshopName(Path) != Path)
        LoadCustomMapByKey(Path);
    else
        Gameplay::OpenLevel(FName(Path), true, "");
}

// M:SS:mmm like the game's own timer (H:MM:SS:mmm from an hour up).
FString SpTime(float64 Seconds)
{
    int Rem = Math::FloorToInt(Seconds * 1000.0 + 0.5);
    int H = Math::FloorToInt(Rem / 3600000.0);
    Rem -= H * 3600000;
    int M = Math::FloorToInt(Rem / 60000.0);
    Rem -= M * 60000;
    int S = Math::FloorToInt(Rem / 1000.0);
    int Milli = Rem - S * 1000;
    FString MS = Milli < 10 ? f"00{Milli}" : (Milli < 100 ? f"0{Milli}" : f"{Milli}");
    FString SS = S < 10 ? f"0{S}" : f"{S}";
    if (H > 0)
    {
        FString MM = M < 10 ? f"0{M}" : f"{M}";
        return f"{H}:{MM}:{SS}:{MS}";
    }
    return f"{M}:{SS}:{MS}";
}

FString SpTimeMs(int Ms)
{
    return SpTime(Ms / 1000.0);
}

// +1.23 / -0.45 (seconds)
FString SpDelta(int Ms)
{
    int A = Ms < 0 ? -Ms : Ms;
    int Whole = Math::FloorToInt(A / 1000.0);
    int Hund = Math::FloorToInt((A - Whole * 1000) / 10.0);
    FString HH = Hund < 10 ? f"0{Hund}" : f"{Hund}";
    FString Sign = Ms < 0 ? "-" : "+";
    return f"{Sign}{Whole}.{HH}";
}

TArray<FString> SpMainMaps()
{
    TArray<FString> Maps;
    Maps.Add("/Game/Levels/DemoConapt/Demo00_Conapt00");
    Maps.Add("/Game/Levels/Gold/Gold_ConaptProject04");
    Maps.Add("/Game/Levels/Gold/Gold_ConaptProject05");
    Maps.Add("/Game/Levels/Gold/Gold_fastlife02");
    Maps.Add("/Game/Levels/Gold/Gold_ConaptProject06");
    Maps.Add("/Game/Levels/Gold/Gold_ConaptProject08");
    Maps.Add("/Game/Levels/Gold/Gold_ConaptProject09");
    Maps.Add("/Game/Levels/DemoConapt/Demo02_Fastlife00");
    Maps.Add("/Game/Levels/DemoConapt/Demo03_Sewers00");
    Maps.Add("/Game/Levels/DemoConapt/Demo04_Sewers01");
    Maps.Add("/Game/Levels/Gold/Gold_roseau");
    Maps.Add("/Game/Levels/Gold/Gold_dreamland");
    Maps.Add("/Game/Levels/Gold/Gold_LaCiudadBaja");
    Maps.Add("/Game/Levels/Gold/Gold_Mechanisms01");
    Maps.Add("/Game/Levels/Gold/Gold_Mechanisms02");
    Maps.Add("/Game/Levels/Gold/Gold_fastlife00");
    Maps.Add("/Game/Levels/Gold/Gold_test02");
    Maps.Add("/Game/Levels/Gold/Gold_test04");
    Maps.Add("/Game/Levels/DemoConapt/Demo10_Dam");
    Maps.Add("/Game/Levels/Gold/Gold_OpenOffice_00");
    Maps.Add("/Game/Levels/DemoConapt/Demo07_Showers00");
    Maps.Add("/Game/Levels/Gold/Gold_Foire");
    Maps.Add("/Game/Levels/Gold/Gold_joan00");
    Maps.Add("/Game/Levels/Gold/Gold_test00");
    Maps.Add("/Game/Levels/Gold/Gold_test01");
    Maps.Add("/Game/Levels/Gold/Gold_windfans");
    Maps.Add("/Game/Levels/Gold/Gold_OpenOffice_01_alt");
    Maps.Add("/Game/Levels/Gold/Gold_Apogee_00");
    Maps.Add("/Game/Levels/Gold/Gold_Apogee_01");
    Maps.Add("/Game/Levels/Gold/Gold_Apogee_02");
    return Maps;
}

// The 31 B-sides (one per main level). Community guides name them; matched to files in the game's pak.
// Confirmed by the player: kreedz = Gold_onlyup, fragment = Gold_fastlife_B, mucuslife03 = Gold_test03,
// mucuslife07 = Gold_test07, og_conapt = ConaptProject00. All 31 confirmed. The game's own
// IsBSideLevel check (SpBSideMaps) overrides this list when it answers.
TArray<FString> SpBSideFallback()
{
    TArray<FString> Maps;
    Maps.Add("/Game/Levels/Gold/Gold_Atago");
    Maps.Add("/Game/Levels/DemoConapt/conapt00_inbounds");
    Maps.Add("/Game/Levels/ConaptProject/ConaptProject00");
    Maps.Add("/Game/Levels/Gold/Gold_Conapt05_lightsout");
    Maps.Add("/Game/Levels/Gold/Gold_EasyLife06");
    Maps.Add("/Game/Levels/Gold/Gold_Ozempic_01");
    Maps.Add("/Game/Levels/Gold/Gold_Ozempic_06");
    Maps.Add("/Game/Levels/Gold/Gold_Ozempic_08");
    Maps.Add("/Game/Levels/Gold/Gold_pirouette");
    Maps.Add("/Game/Levels/Gold/Gold_Portokalopita_02");
    Maps.Add("/Game/Levels/DemoConapt/Demo03_Sewers02");
    Maps.Add("/Game/Levels/Gold/Gold_daurade");
    Maps.Add("/Game/Levels/Gold/Gold_tsukuba");
    Maps.Add("/Game/Levels/Gold/Gold_bajareverse");
    Maps.Add("/Game/Levels/Gold/Gold_Mechanisms03");
    Maps.Add("/Game/Levels/Gold/Gold_knopf");
    Maps.Add("/Game/Levels/afterwork_00");
    Maps.Add("/Game/Levels/Gold/Gold_GironStraat");
    Maps.Add("/Game/Levels/Gold/Gold_dhust_02");
    Maps.Add("/Game/Levels/Gold/Gold_jetboil00");
    Maps.Add("/Game/Levels/Gold/Gold_nightlife");
    Maps.Add("/Game/Levels/Gold/Gold_garbek00");
    Maps.Add("/Game/Levels/Gold/Gold_windpipe");
    Maps.Add("/Game/Levels/Gold/Gold_StreetLife");
    Maps.Add("/Game/Levels/Gold/Gold_StreetLife01");
    Maps.Add("/Game/Levels/Gold/Gold_StreetLife02");
    Maps.Add("/Game/Levels/Gold/Gold_StreetLife03");
    Maps.Add("/Game/Levels/Gold/Gold_fastlife_B");
    Maps.Add("/Game/Levels/Gold/Gold_onlyup");
    Maps.Add("/Game/Levels/Gold/Gold_test07");
    Maps.Add("/Game/Levels/Gold/Gold_test03");
    return Maps;
}

// Every non-main level worth asking the game about.
TArray<FString> SpBSideCandidates()
{
    TArray<FString> Maps = SpBSideFallback();
    Maps.Add("/Game/Levels/Gold/Gold_fallfromhigh");
    Maps.Add("/Game/Levels/DemoConapt/Demo01_Conapt01");
    return Maps;
}

// B-sides as the game itself reports them (Utilities.GlobalUtilities IsBSideLevel); the fixed list above
// is only used if the game answers "no" for everything.
TArray<FString> SpBSideMaps()
{
    TArray<FString> All = SpBSideCandidates();
    TArray<FString> Live;
    for (int i = 0; i < All.Num(); i++)
    {
        FString Short = SpShort(All[i]);
        if (IsBSideLevel(Short))
            Live.Add(All[i]);
    }
    if (Live.Num() == 0)
        return SpBSideFallback();
    return Live;
}

// Playable levels in the pak that are neither main maps nor B-sides (dev / unreleased; some may have no finish).
TArray<FString> SpOtherMaps()
{
    TArray<FString> Maps;
    Maps.Add("/Game/Levels/Gold/Gold_fallfromhigh");
    Maps.Add("/Game/Levels/DemoConapt/Demo01_Conapt01");
    TArray<FString> Ws = SpWorkshopKeys();
    for (int i = 0; i < Ws.Num(); i++)
        Maps.Add(Ws[i]);
    return Maps;
}

FString SpRacetrack() { return "/Game/Levels/Gold/Gold_racetrack"; }
FString SpCredits() { return "/Game/Levels/Gold/Gold_Credits00"; }

// Setup choices (save slot ShufflePercentSettings).
UCLASS()
class UShufflePercentSettings : USaveGame
{
    UPROPERTY()
    int Length = 0;              // 0 = every included level
    UPROPERTY()
    bool bRacetrackFirst = true;
    UPROPERTY()
    bool bCreditsLast = true;
    UPROPERTY()
    TArray<FString> Excluded;    // full level paths left out of the shuffle
    UPROPERTY()
    bool bChallenge = false;     // CHALLENGE mode: 5 random levels with a target time each
    UPROPERTY()
    int Tier = 1;                // 0 Chill, 1 Normal, 2 Hard
    UPROPERTY()
    bool bPlaylist = false;      // PLAYLIST mode: your own ordered, named list, never paused
    UPROPERTY()
    int PlIndex = -1;            // which saved playlist is selected
}

// Every Shuffle% run with its splits, for the run-history viewer (save slot ShufflePercentRuns).
// Per-level arrays are flat: run i owns Counts[i] consecutive entries, in order.
UCLASS()
class UShufflePercentRuns : USaveGame
{
    UPROPERTY()
    TArray<FString> Ids;
    UPROPERTY()
    TArray<FString> Titles;
    UPROPERTY()
    TArray<int> Counts;
    UPROPERTY()
    TArray<bool> Done;
    UPROPERTY()
    TArray<int> Kinds;      // 0 shuffle, 1 challenge, 2 playlist
    UPROPERTY()
    TArray<FString> Maps;
    UPROPERTY()
    TArray<int> Il;
    UPROPERTY()
    TArray<int> Prev;
    UPROPERTY()
    TArray<int> Cum;
    UPROPERTY()
    TArray<int> Target;
}

// Saved custom playlists (save slot ShufflePercentPlaylists). Items is every playlist's levels, back to back.
UCLASS()
class UShufflePercentPlaylists : USaveGame
{
    UPROPERTY()
    TArray<FString> Names;
    UPROPERTY()
    TArray<int> Counts;
    UPROPERTY()
    TArray<bool> Race;
    UPROPERTY()
    TArray<bool> Cred;
    UPROPERTY()
    TArray<FString> Items;
}

// Best times seen in SHUFFLE% runs (save slot ShufflePercentStats). Written from now on.
UCLASS()
class UShufflePercentStats : USaveGame
{
    UPROPERTY()
    TArray<FString> Maps;
    UPROPERTY()
    TArray<int> BestIlMs;
    // Best finished run per playlist length.
    UPROPERTY()
    TArray<int> RunLengths;
    UPROPERTY()
    TArray<int> RunBestMs;
    UPROPERTY()
    int RunsFinished = 0;
}

// ---- small panel widget (built in code), used for the setup screen and the in-run splits ----

// A draggable window's position: centre in screen units, so it stays put when the window resizes.
struct FSpDrag
{
    float64 CX = -1;
    float64 CY = -1;
    bool bOn = false;
    float64 GX = 0;
    float64 GY = 0;
}

UCLASS()
class USpMenu : UUserWidget
{
    // Set for the in-run splits panel: widgets keep ticking while the game is paused, so F8 can close it.
    UShufflePercentSubsystem Owner;

    UFUNCTION(BlueprintOverride)
    void Tick(FGeometry MyGeometry, float InDeltaTime)
    {
        if (Owner != nullptr)
            Owner.SpTick();
    }

    UCanvasPanel Root;
    UCanvasPanel Panel;
    UImage Accent;
    UImage Bar;
    UTextBlock Title;
    UTextBlock Subtitle;
    TArray<UTextBlock> Cells;
    UTextBlock Footer;
    UTextBlock Footer2;
    UTextBlock CloseT;
    TArray<float> ColX;
    FSlateFontInfo BaseFont;
    bool bBuilt = false;
    float PanelH = 740;
    float BasePosX = 0;
    UImage Bg;
    UImage RuleTop;
    UImage RuleBottom;
    UCanvasPanelSlot PanelSlot;
    UCanvasPanelSlot BgSlot;

    void Build(float W, float H, float AnchorX, float PosX)
    {
        if (bBuilt)
            return;
        Root = Cast<UCanvasPanel>(ConstructWidget(TSubclassOf<UWidget>(UCanvasPanel::StaticClass())));
        if (Root == nullptr)
            return;
        SetRootWidget(Root);
        BaseFont = FindGameFont();

        Panel = Cast<UCanvasPanel>(ConstructWidget(TSubclassOf<UWidget>(UCanvasPanel::StaticClass())));
        UCanvasPanelSlot PS = Root.AddChildToCanvas(Panel);
        FAnchors Mid;
        Mid.Minimum = FVector2D(AnchorX, 0.5);
        Mid.Maximum = FVector2D(AnchorX, 0.5);
        PS.SetAnchors(Mid);
        PS.SetAlignment(FVector2D(AnchorX, 0.5));
        PS.SetPosition(FVector2D(PosX, 0));
        PS.SetSize(FVector2D(W, H));
        PanelH = H;
        BasePosX = PosX;
        PanelSlot = PS;

        Bg = AddRect(Panel, FLinearColor(0.025, 0.027, 0.034, 0.94), 0, 0, W, H);
        BgSlot = Cast<UCanvasPanelSlot>(Bg.Slot);
        Accent = AddRect(Panel, SpGold(), 0, 0, W, 4);
        RuleTop = AddRect(Panel, FLinearColor(1, 1, 1, 0.07), 20, SP_ROW_Y - 8, W - 40, 1);
        Bar = AddRect(Panel, FLinearColor(1, 0.78, 0.2, 0.16), 10, SP_ROW_Y, W - 20, SP_ROW_H);
        CloseT = AddText(Panel, "[ X ]", 13, SpGold(), W - 90, 16);
        Title = AddText(Panel, "", 22, SpWhite(), 24, 16);
        Subtitle = AddText(Panel, "", 11, SpGrey(), 26, 52);
        for (int r = 0; r < SP_ROWS; r++)
        {
            for (int c = 0; c < SP_COLS; c++)
            {
                float X = 24;
                if (c < ColX.Num())
                    X = ColX[c];
                Cells.Add(AddText(Panel, "", 13, SpWhite(), X, SP_ROW_Y + r * SP_ROW_H));
            }
        }
        RuleBottom = AddRect(Panel, FLinearColor(1, 1, 1, 0.07), 20, H - 68, W - 40, 1);
        Footer = AddText(Panel, "", 11, SpGrey(), 24, H - 58);
        Footer2 = AddText(Panel, "", 11, SpGrey(), 24, H - 34);
        bBuilt = true;
    }

    // Offset the whole panel from its home position (used for drag-to-move).
    void Move(float X, float Y)
    {
        if (bBuilt)
            PanelSlot.SetPosition(FVector2D(BasePosX + X, Y));
    }

    // Change the panel width (the setup screen grows with the number of category columns).
    void Resize(float W)
    {
        if (!bBuilt)
            return;
        PanelSlot.SetSize(FVector2D(W, PanelH));
        BgSlot.SetSize(FVector2D(W, PanelH));
        Cast<UCanvasPanelSlot>(Accent.Slot).SetSize(FVector2D(W, 4));
        Cast<UCanvasPanelSlot>(RuleTop.Slot).SetSize(FVector2D(W - 40, 1));
        Cast<UCanvasPanelSlot>(RuleBottom.Slot).SetSize(FVector2D(W - 40, 1));
        Cast<UCanvasPanelSlot>(CloseT.Slot).SetPosition(FVector2D(W - 90, 16));
    }

    FSlateFontInfo FindGameFont()
    {
        TArray<UUserWidget> Shown;
        Widget::GetAllWidgetsOfClass(Shown, UUserWidget::StaticClass(), true);
        for (int i = 0; i < Shown.Num(); i++)
        {
            if (Shown[i] == nullptr || Shown[i] == this)
                continue;
            TArray<UWidget> Inner;
            Shown[i].GetAllWidgets(Inner);
            for (int j = 0; j < Inner.Num(); j++)
            {
                UTextBlock Text = Cast<UTextBlock>(Inner[j]);
                if (Text != nullptr)
                    return Text.Font;
            }
        }
        UTextBlock Fallback = Cast<UTextBlock>(ConstructWidget(TSubclassOf<UWidget>(UTextBlock::StaticClass())));
        return Fallback.Font;
    }

    UImage AddRect(UCanvasPanel Into, FLinearColor Color, float X, float Y, float SX, float SY)
    {
        UImage Img = Cast<UImage>(ConstructWidget(TSubclassOf<UWidget>(UImage::StaticClass())));
        Img.SetColorAndOpacity(Color);
        UCanvasPanelSlot S = Into.AddChildToCanvas(Img);
        S.SetPosition(FVector2D(X, Y));
        S.SetSize(FVector2D(SX, SY));
        return Img;
    }

    UTextBlock AddText(UCanvasPanel Into, FString Value, int Size, FLinearColor Color, float X, float Y)
    {
        UTextBlock Text = Cast<UTextBlock>(ConstructWidget(TSubclassOf<UWidget>(UTextBlock::StaticClass())));
        FSlateFontInfo Font = BaseFont;
        Font.Size = Size;
        Text.SetFont(Font);
        Text.SetColorAndOpacity(FSlateColor(Color));
        Text.SetShadowOffset(FVector2D(1, 1));
        Text.SetShadowColorAndOpacity(FLinearColor(0, 0, 0, 0.7));
        Text.SetText(FText::FromString(Value));
        UCanvasPanelSlot S = Into.AddChildToCanvas(Text);
        S.SetPosition(FVector2D(X, Y));
        S.SetAutoSize(true);
        return Text;
    }

    void SetLine(UTextBlock T, FString Value, FLinearColor C)
    {
        T.SetText(FText::FromString(Value));
        T.SetColorAndOpacity(FSlateColor(C));
    }

    void Cell(int Row, int Col, FString Value, FLinearColor C)
    {
        if (Row < 0 || Row >= SP_ROWS || Col < 0 || Col >= SP_COLS)
            return;
        SetLine(Cells[Row * SP_COLS + Col], Value, C);
    }

    void ClearRows()
    {
        for (int i = 0; i < Cells.Num(); i++)
            SetLine(Cells[i], "", SpWhite());
    }

    TArray<UButton> Hits;

    // Invisible click area (the text underneath stays visible).
    void AddHit(float X, float Y, float W, float H)
    {
        UButton B = Cast<UButton>(ConstructWidget(TSubclassOf<UWidget>(UButton::StaticClass())));
        B.SetBackgroundColor(FLinearColor(0, 0, 0, 0));
        B.SetColorAndOpacity(FLinearColor(1, 1, 1, 0));
        UCanvasPanelSlot S = Panel.AddChildToCanvas(B);
        S.SetPosition(FVector2D(X, Y));
        S.SetSize(FVector2D(W, H));
        Hits.Add(B);
    }

    void SetBar(bool bShow, float X, float Y, float W, float H)
    {
        if (!bShow)
        {
            Bar.SetVisibility(ESlateVisibility::Collapsed);
            return;
        }
        Bar.SetVisibility(ESlateVisibility::HitTestInvisible);
        UCanvasPanelSlot S = Cast<UCanvasPanelSlot>(Bar.Slot);
        S.SetPosition(FVector2D(X, Y));
        S.SetSize(FVector2D(W, H));
    }

    void SetCursor(int Row)
    {
        if (Row < 0 || Row >= SP_ROWS)
        {
            Bar.SetVisibility(ESlateVisibility::Collapsed);
            return;
        }
        Bar.SetVisibility(ESlateVisibility::HitTestInvisible);
        UCanvasPanelSlot S = Cast<UCanvasPanelSlot>(Bar.Slot);
        S.SetPosition(FVector2D(10, SP_ROW_Y + Row * SP_ROW_H));
    }
}


// Run state lives in the mod's own save slot so it survives level loads.
UCLASS()
class UShufflePercentSave : USaveGame
{
    UPROPERTY()
    TArray<FString> Order;
    UPROPERTY()
    int Index = -1;
    UPROPERTY()
    bool bActive = false;
    UPROPERTY()
    float64 AccumSeconds = 0;
    // Time from reset/abandoned attempts on the current level (Index), so resets never take time off.
    UPROPERTY()
    float64 LevelBankedSeconds = 0;
    UPROPERTY()
    int LevelBankedIndex = -1;
    UPROPERTY()
    int LevelResets = 0;
    // UTC start time, identifies the run in the history log.
    UPROPERTY()
    FString RunId;
    // Per finished level (slot order): IL time, the best IL before this one (0 = none), run total.
    UPROPERTY()
    TArray<int> SplitIl;
    UPROPERTY()
    TArray<int> SplitPrevBest;
    UPROPERTY()
    TArray<int> SplitCum;
    // CHALLENGE runs: target IL (ms) per level, slot order.
    UPROPERTY()
    bool bChallenge = false;
    UPROPERTY()
    TArray<int> TargetMs;
    UPROPERTY()
    bool bOrdered = false;     // custom playlist run: fixed order, the F8 panel never pauses
    UPROPERTY()
    FString PlayName;
}

// Permanent log of every SHUFFLE% run start and level completion (save slot ShufflePercentHistory).
// One versioned, pipe-separated line per entry - tools/export_history.py turns it into CSV/JSON.
//   v1|RUN|RunId|UtcTime|Map1;Map2;...                         (run started, full order)
//   v1|LEVEL|RunId|Slot|Map|IL_ms|Reset_ms|Resets|Level_ms|Run_ms|Lap|Final|UtcTime
UCLASS()
class UShufflePercentHistory : USaveGame
{
    UPROPERTY()
    TArray<FString> Entries;
}

UCLASS()
class UShufflePercentSubsystem : UScriptWorldSubsystem
{
    UUserWidget InjectedMenu;
    UUserWidget ShuffleEntry;

    float64 Baseline = 0;
    float64 BaselineLevelTime = 0;
    bool bBaselineSet = false;
    bool bAdvancing = false;

    // Run timer state for this level.
    float64 Accum = 0;          // finished levels, from the save
    float64 LevelBanked = 0;    // earlier attempts on this level
    float64 LastLive = 0;       // previous IL clock sample
    int RunIndex = -1;
    int LevelResets = 0;
    bool bClockSeen = false;    // the IL clock has run in this level
    UTextBlock RunText;

    UFUNCTION(BlueprintOverride)
    void OnWorldBeginPlay()
    {
        UShufflePercentSave Run = LoadRun();
        if (Gameplay::GetCurrentLevelName(true).Contains("MainMenu"))
        {
            // Returning to the menu ends any run in progress.
            if (Run != nullptr && Run.bActive)
            {
                Run.bActive = false;
                SaveRun(Run);
            }
            bMainMenuWorld = true;
            System::SetTimer(this, n"PollMainMenu", 0.5, true);
            return;
        }
        if (Run == nullptr || !Run.bActive)
        {
            // No run: make sure a run timer left in the (persistent) HUD is hidden.
            System::SetTimer(this, n"HideRunText", 0.5, false);
            return;
        }
        {
            Accum = Run.AccumSeconds;
            RunIndex = Run.Index;
            RunCache = Run;
            Stats = LoadStats();
            if (Run.Index >= 0 && Run.Index < Run.Order.Num())
                LevelStartBest = SpGameBestMs(Run.Order[Run.Index]);
            System::SetTimer(this, n"SpTick", 0.02, true);
            if (Run.LevelBankedIndex == Run.Index)
            {
                LevelBanked = Run.LevelBankedSeconds;
                LevelResets = Run.LevelResets;
            }
            System::SetTimer(this, n"PollRun", 0.01, true);
            System::SetTimer(this, n"AttachHud", 0.5, true);
        }
    }

    // ---- level completion + run timer ------------------------------------------------------

    UFUNCTION()
    void PollRun()
    {
        UNewVholumeGameInstance GI = Cast<UNewVholumeGameInstance>(Gameplay::GetGameInstance());
        if (GI == nullptr)
            return;
        float64 LevelTime = GI.LastLevelTimer.GetTotalSeconds();
        if (!bBaselineSet)
        {
            Baseline = GI.LastCompletionStatTime;
            BaselineLevelTime = LevelTime;
            bBaselineSet = true;
        }
        // Either signal counts: EndTimer writes LastLevelTimer on every finish, and RecordCompletion
        // writes LastCompletionStatTime unless its own duplicate check skips it (same map as the
        // previous completion, e.g. racetrack again at the start of a new run).
        if (!bAdvancing && (GI.LastCompletionStatTime != Baseline || LevelTime != BaselineLevelTime))
        {
            bAdvancing = true;
            // The game's own final IL time for this level, plus any earlier attempts on it.
            float64 LevelTotal = LevelBanked + LevelTime;
            Accum += LevelTotal;
            UShufflePercentSave Run = LoadRun();
            if (Run != nullptr)
            {
                int Slot = Run.Index + 1;
                int Lap = GI.bIsLapMode ? 1 : 0;
                int Final = Run.Index >= Run.Order.Num() - 1 ? 1 : 0;
                FString Map = Gameplay::GetCurrentLevelName(true);
                FString Utc = FDateTime::UtcNow().ToString();
                int IlMs = Ms(LevelTime);
                int ResetMs = Ms(LevelBanked);
                int LevelMs = Ms(LevelTotal);
                int RunMs = Ms(Accum);
                LogEntry(f"v1|LEVEL|{Run.RunId}|{Slot}|{Map}|{IlMs}|{ResetMs}|{LevelResets}|{LevelMs}|{RunMs}|{Lap}|{Final}|{Utc}");
                if (Run.Index >= 0 && Run.Index < Run.Order.Num() && Run.SplitIl.Num() == Run.Index)
                {
                    int Prev = RecordStats(Run.Order[Run.Index], IlMs, Final == 1 && !Run.bChallenge && !Run.bOrdered, RunMs, Run.Order.Num());
                    // Compare against the game's PB as it was when the level started.
                    if (LevelStartBest > 0)
                        Prev = LevelStartBest;
                    Run.SplitIl.Add(IlMs);
                    Run.SplitPrevBest.Add(Prev);
                    Run.SplitCum.Add(RunMs);
                }
                Run.AccumSeconds = Accum;
                Run.LevelBankedSeconds = 0;
                Run.LevelBankedIndex = -1;
                Run.LevelResets = 0;
                SaveRun(Run);
                RunCache = Run;
                SaveRunRecord(Run, false);
            }
            LevelBanked = 0;
            LevelResets = 0;
            // The game's end-of-level leaderboard is opened by its Blueprint once the scores arrive (a varying
            // delay). Switching before it has opened made it open late, in the next map. So wait until it is
            // on screen, then switch a moment later: the old map takes it down and nothing is left pending.
            // Only looks; never hides it or changes input. The next lap's clock is not counted while waiting.
            // Lap maps (racetrack) loop: leaving while the lap is still "finished" carried that state into the
            // next map, which then opened its own leaderboard on load. So on lap maps the game's own lap restart
            // is done first (see WaitForLeaderboard).
            FinishReal = Gameplay::GetRealTimeSeconds();
            bLbSeen = false;
            bLapWait = GI.bIsLapMode;
            bLapRestarted = false;
            System::SetTimer(this, n"WaitForLeaderboard", 0.05, true);
        }

        float64 Live = 0;
        if (!bAdvancing)
        {
            if (GI.IsRunClockActive())
                bClockSeen = true;
            if (bClockSeen)
                Live = GI.GetTimer().GetTotalSeconds();
            // A reset drops the IL clock back: keep the time that attempt had reached.
            if (Live < LastLive - 0.05)
            {
                if (RunIndex == 0)
                {
                    // First level: a reset to start is still a fresh run, so the clock goes back to 0.
                    LevelBanked = 0;
                    LevelResets = 0;
                    UShufflePercentSave R0 = LoadRun();
                    if (R0 != nullptr && R0.Index == 0)
                    {
                        R0.LevelBankedSeconds = 0;
                        R0.LevelBankedIndex = -1;
                        R0.LevelResets = 0;
                        SaveRun(R0);
                    }
                }
                else
                    BankAttempt(LastLive);
            }
            LastLive = Live;
        }
        PanelLive = Live;
        RunTotal = Accum + LevelBanked + Live;
        if (RunText == nullptr || RunText.GetParent() == nullptr)
            RunText = FindOurText();
        if (RunText == nullptr)
            AttachHud();
        if (RunText != nullptr)
            RunText.SetText(FText::FromString(FormatTime(Accum + LevelBanked + Live)));
    }

    void BankAttempt(float64 Seconds)
    {
        LevelBanked += Seconds;
        LevelResets++;
        UShufflePercentSave Run = LoadRun();
        if (Run != nullptr && Run.Index == RunIndex)
        {
            Run.LevelBankedSeconds = LevelBanked;
            Run.LevelBankedIndex = RunIndex;
            Run.LevelResets = LevelResets;
            SaveRun(Run);
        }
    }

    int Ms(float64 Seconds)
    {
        return Math::FloorToInt(Seconds * 1000.0 + 0.5);
    }

    void LogEntry(FString Line)
    {
        UShufflePercentHistory History = Cast<UShufflePercentHistory>(Gameplay::LoadGameFromSlot("ShufflePercentHistory", 0));
        if (History == nullptr)
            History = Cast<UShufflePercentHistory>(Gameplay::CreateSaveGameObject(TSubclassOf<USaveGame>(UShufflePercentHistory::StaticClass())));
        if (History == nullptr)
            return;
        History.Entries.Add(Line);
        Gameplay::SaveGameToSlot(History, "ShufflePercentHistory", 0);
    }

    float64 FinishReal = 0;
    bool bLbSeen = false;
    float64 LbSeenAt = 0;

    bool LeaderboardOnScreen()
    {
        TArray<UUserWidget> Widgets;
        Widget::GetAllWidgetsOfClass(Widgets, UUserWidget::StaticClass(), false);
        for (int i = 0; i < Widgets.Num(); i++)
        {
            UUserWidget W = Widgets[i];
            if (W != nullptr && W.IsInViewport() && W.IsVisible() && W.GetClass().GetName().ToString().Contains("Leaderboard"))
                return true;
        }
        return false;
    }

    bool bLapWait = false;
    bool bLapRestarted = false;
    float64 LapRestartAt = 0;

    UFUNCTION()
    void WaitForLeaderboard()
    {
        float64 T = Gameplay::GetRealTimeSeconds() - FinishReal;
        if (bLapWait)
        {
            // Lap map: do the game's own lap restart (what its loop does after every lap), which clears the
            // finished state, then leave a moment later. The game's finish code has already run (we only get
            // here after EndTimer wrote the lap time).
            if (!bLapRestarted && T >= 0.25)
            {
                ANewParkourCharacter Pc = Cast<ANewParkourCharacter>(Gameplay::GetPlayerCharacter(0));
                if (Pc != nullptr)
                    Pc.BeginNewRunFromStart();
                bLapRestarted = true;
                LapRestartAt = T;
            }
            if (bLapRestarted && T >= LapRestartAt + 0.3)
            {
                System::ClearTimer(this, "WaitForLeaderboard");
                AdvanceRun();
            }
            return;
        }
        if (!bLbSeen && LeaderboardOnScreen())
        {
            bLbSeen = true;
            LbSeenAt = T;
        }
        if ((bLbSeen && T >= LbSeenAt + 0.25) || T >= 8.0)
        {
            System::ClearTimer(this, "WaitForLeaderboard");
            AdvanceRun();
        }
    }

    UFUNCTION()
    void AdvanceRun()
    {
        UShufflePercentSave Run = LoadRun();
        if (Run == nullptr || !Run.bActive)
            return;
        Run.Index++;
        if (Run.Index >= Run.Order.Num())
        {
            Run.bActive = false;    // run complete
            SaveRun(Run);
            RunCache = Run;
            SaveRunRecord(Run, true);
            bFinalShown = true;
            PanelScroll = 0;
            SetPanel(true, false);  // show the full splits automatically (no pause)
            return;
        }
        SaveRun(Run);
        SpOpen(Run.Order[Run.Index]);
    }

    FString FormatTime(float64 Seconds)
    {
        return SpTime(Seconds);
    }

    // ---- HUD: a smaller text above the game's own timer ----------------------------------
    // Our text block lives in the on-screen Widget_GameplayUI and is recognised by a render-opacity marker.

    UUserWidget FindGameplayUI()
    {
        TArray<UUserWidget> Widgets;
        Widget::GetAllWidgetsOfClass(Widgets, UUserWidget::StaticClass(), false);
        // Each level makes its own HUD; the previous level's copy can linger off-screen for a while.
        for (int i = 0; i < Widgets.Num(); i++)
        {
            UUserWidget W = Widgets[i];
            if (W != nullptr && W.IsInViewport() && W.GetClass().GetName().ToString().Contains("GameplayUI"))
                return W;
        }
        return nullptr;
    }

    UTextBlock FindNamedText(TArray<UWidget> All, FString WantName)
    {
        for (int i = 0; i < All.Num(); i++)
        {
            UTextBlock T = Cast<UTextBlock>(All[i]);
            if (T != nullptr && T.GetName().ToString() == WantName)
                return T;
        }
        return nullptr;
    }

    UTextBlock FindOurText()
    {
        UUserWidget Gui = FindGameplayUI();
        if (Gui == nullptr)
            return nullptr;
        TArray<UWidget> All;
        Gui.GetAllWidgets(All);
        for (int i = 0; i < All.Num(); i++)
        {
            UTextBlock T = Cast<UTextBlock>(All[i]);
            if (T != nullptr && Math::Abs(T.GetRenderOpacity() - SHUFFLE_TEXT_MARKER) < 0.0005)
                return T;
        }
        return nullptr;
    }

    UFUNCTION()
    void HideRunText()
    {
        UTextBlock T = FindOurText();
        if (T != nullptr)
            T.SetVisibility(ESlateVisibility::Collapsed);
    }

    UFUNCTION()
    void AttachHud()
    {
        if (RunText == nullptr || RunText.GetParent() == nullptr)
            RunText = FindOurText();
        if (RunText != nullptr)
        {
            RunText.SetVisibility(ESlateVisibility::HitTestInvisible);
            System::ClearTimer(this, "AttachHud");
            return;
        }
        UUserWidget Gui = FindGameplayUI();
        if (Gui == nullptr)
            return;
        TArray<UWidget> All;
        Gui.GetAllWidgets(All);
        UTextBlock Timer = FindNamedText(All, "TimerText");
        if (Timer == nullptr)
            return;
        UCanvasPanel Canvas = Cast<UCanvasPanel>(Timer.GetParent());
        UCanvasPanelSlot Src = Cast<UCanvasPanelSlot>(Timer.Slot);
        if (Canvas == nullptr || Src == nullptr)
            return;
        UTextBlock Text = Cast<UTextBlock>(Gui.ConstructWidget(TSubclassOf<UWidget>(UTextBlock::StaticClass())));
        if (Text == nullptr)
            return;
        FSlateFontInfo Font = Timer.Font;
        Font.Size = Font.Size * 0.55;
        Text.SetFont(Font);
        Text.SetColorAndOpacity(Timer.ColorAndOpacity);
        Text.SetShadowOffset(FVector2D(1, 1));
        Text.SetShadowColorAndOpacity(FLinearColor(0, 0, 0, 0.6));
        Text.SetRenderOpacity(SHUFFLE_TEXT_MARKER);
        Text.SetVisibility(ESlateVisibility::HitTestInvisible);
        Text.SetText(FText::FromString(FormatTime(Accum)));

        UCanvasPanelSlot Dst = Canvas.AddChildToCanvas(Text);
        if (Dst != nullptr)
        {
            // Same corner/alignment as the game timer, one small line above it.
            Dst.SetAnchors(Src.GetAnchors());
            Dst.SetAlignment(Src.GetAlignment());
            Dst.SetAutoSize(true);
            float64 LineHeight = Font.Size * 1.4;
            Dst.SetPosition(Src.GetPosition() - FVector2D(0, LineHeight + 2));
            Dst.SetZOrder(Src.GetZOrder() + 1);
        }
        RunText = Text;
        System::ClearTimer(this, "AttachHud");
    }

    // ---- v2: settings, stats, setup screen, splits panel, result-screen cleanup -------------

    USpMenu SetupMenu;
    USpMenu PanelMenu;
    UShufflePercentSettings Cfg;
    UShufflePercentStats Stats;
    UShufflePercentSave RunCache;
    bool bMainMenuWorld = false;
    bool bSetupOpen = false;
    bool bPanelOpen = false;
    int LevelStartBest = 0;     // the game's PB for the current level when it loaded
    bool bFinalShown = false;   // run finished: panel stays up as the results screen
    int PanelScroll = 0;
    int Cur = 0;
    int Top = 0;
    float64 FrameStamp = -1;
    float64 NextPanelDraw = 0;
    float64 PanelLive = 0;
    float64 RunTotal = 0;
    TArray<bool> KeyWasDown;
    TArray<float64> KeyRepeatAt;

    UShufflePercentSettings LoadCfg()
    {
        UShufflePercentSettings C = Cast<UShufflePercentSettings>(Gameplay::LoadGameFromSlot("ShufflePercentSettings", 0));
        if (C == nullptr)
            C = Cast<UShufflePercentSettings>(Gameplay::CreateSaveGameObject(TSubclassOf<USaveGame>(UShufflePercentSettings::StaticClass())));
        return C;
    }

    void SaveCfg()
    {
        if (Cfg != nullptr)
            Gameplay::SaveGameToSlot(Cfg, "ShufflePercentSettings", 0);
    }

    UShufflePercentStats LoadStats()
    {
        UShufflePercentStats S = Cast<UShufflePercentStats>(Gameplay::LoadGameFromSlot("ShufflePercentStats", 0));
        if (S == nullptr)
            S = Cast<UShufflePercentStats>(Gameplay::CreateSaveGameObject(TSubclassOf<USaveGame>(UShufflePercentStats::StaticClass())));
        return S;
    }

    int BestIlFor(FString Path)
    {
        // Prefer the game's own personal best; fall back to the best seen in Shuffle% runs.
        int GameBest = SpGameBestMs(Path);
        if (GameBest > 0)
            return GameBest;
        if (Stats == nullptr)
            return 0;
        FString Key = SpShort(Path);
        for (int i = 0; i < Stats.Maps.Num(); i++)
        {
            if (Stats.Maps[i] == Key)
                return Stats.BestIlMs[i];
        }
        return 0;
    }

    int BestRunFor(int Length)
    {
        if (Stats == nullptr)
            return 0;
        for (int i = 0; i < Stats.RunLengths.Num(); i++)
        {
            if (Stats.RunLengths[i] == Length)
                return Stats.RunBestMs[i];
        }
        return 0;
    }

    // Records a finished level; returns the previous best IL for it (0 = none).
    int RecordStats(FString Path, int IlMs, bool bFinal, int RunMs, int Length)
    {
        UShufflePercentStats S = LoadStats();
        if (S == nullptr)
            return 0;
        FString Key = SpShort(Path);
        int Prev = 0;
        int Found = -1;
        for (int i = 0; i < S.Maps.Num(); i++)
        {
            if (S.Maps[i] == Key)
                Found = i;
        }
        if (Found < 0)
        {
            S.Maps.Add(Key);
            S.BestIlMs.Add(IlMs);
        }
        else
        {
            Prev = S.BestIlMs[Found];
            if (IlMs > 0 && (Prev <= 0 || IlMs < Prev))
                S.BestIlMs[Found] = IlMs;
        }
        if (bFinal)
        {
            S.RunsFinished++;
            int RunFound = -1;
            for (int i = 0; i < S.RunLengths.Num(); i++)
            {
                if (S.RunLengths[i] == Length)
                    RunFound = i;
            }
            if (RunFound < 0)
            {
                S.RunLengths.Add(Length);
                S.RunBestMs.Add(RunMs);
            }
            else if (RunMs < S.RunBestMs[RunFound])
                S.RunBestMs[RunFound] = RunMs;
        }
        Gameplay::SaveGameToSlot(S, "ShufflePercentStats", 0);
        Stats = S;
        return Prev;
    }

    // ---- keys ----

    bool PollKey(APlayerController PC, FKey Key, int Slot, bool bRepeat)
    {
        while (KeyWasDown.Num() <= Slot)
        {
            KeyWasDown.Add(false);
            KeyRepeatAt.Add(0);
        }
        bool bDown = PC.IsInputKeyDown(Key);
        bool bHit = false;
        float64 Now = Gameplay::GetRealTimeSeconds();
        if (bDown && !KeyWasDown[Slot])
        {
            bHit = true;
            KeyRepeatAt[Slot] = Now + 0.35;
        }
        else if (bDown && bRepeat && Now >= KeyRepeatAt[Slot])
        {
            bHit = true;
            KeyRepeatAt[Slot] = Now + 0.06;
        }
        KeyWasDown[Slot] = bDown;
        return bHit;
    }

    // ---- window placement + dragging (setup, splits panel, run history) ----

    FSpDrag SetupDrag;
    FSpDrag PanelDrag;
    FSpDrag HistDrag;

    FVector2D SpScreen()
    {
        FVector2D VS = WidgetLayout::GetViewportSize();
        float64 Sc = WidgetLayout::GetViewportScale();
        if (Sc <= 0.01)
            Sc = 1.0;
        return FVector2D(VS.X / Sc, VS.Y / Sc);
    }

    // Keep the window on screen and apply its position (Menu is anchored to the right-middle).
    void DragPlace(FSpDrag& D, USpMenu Menu, float64 W, float64 H, float64 Margin)
    {
        if (Menu == nullptr)
            return;
        FVector2D S = SpScreen();
        if (D.CX < 0)
        {
            D.CX = S.X - Margin - 0.5 * W;
            D.CY = 0.5 * S.Y;
        }
        D.CX = Math::Clamp(D.CX, Math::Min(0.5 * W, 0.5 * S.X), Math::Max(0.5 * W, S.X - 0.5 * W));
        D.CY = Math::Clamp(D.CY, Math::Min(0.5 * H, 0.5 * S.Y), Math::Max(0.5 * H, S.Y - 0.5 * H));
        Menu.Move(D.CX + 0.5 * W - S.X, D.CY - 0.5 * S.Y);
    }

    // Follow the mouse while a drag is on; returns the pointer in window coordinates.
    FVector2D DragLocal(FSpDrag& D, float64 W, float64 H, bool bDown)
    {
        FVector2D M = WidgetLayout::GetMousePositionOnViewport();
        if (D.bOn)
        {
            if (!bDown)
                D.bOn = false;
            else
            {
                D.CX = M.X - D.GX;
                D.CY = M.Y - D.GY;
            }
        }
        FVector2D S = SpScreen();
        float64 CX = D.CX < 0 ? 0.5 * S.X : D.CX;
        float64 CY = D.CY < 0 ? 0.5 * S.Y : D.CY;
        return FVector2D(M.X - (CX - 0.5 * W), M.Y - (CY - 0.5 * H));
    }

    void DragBegin(FSpDrag& D, float64 W, float64 H, FVector2D Local)
    {
        FVector2D M = WidgetLayout::GetMousePositionOnViewport();
        D.bOn = true;
        D.GX = M.X - (M.X - Local.X + 0.5 * W);
        D.GY = M.Y - (M.Y - Local.Y + 0.5 * H);
    }

    bool InWindow(FVector2D L, float64 W, float64 H)
    {
        return L.X >= 0 && L.X <= W && L.Y >= 0 && L.Y <= H;
    }

    bool InCloseBox(FVector2D L, float64 W)
    {
        return L.X >= W - 100 && L.X <= W - 10 && L.Y >= 6 && L.Y <= 44;
    }

    // Mouse wheel: -1 up, +1 down.
    int WheelDir(APlayerController PC)
    {
        if (PC.WasInputKeyJustPressed(EKeys::MouseScrollUp))
            return -1;
        if (PC.WasInputKeyJustPressed(EKeys::MouseScrollDown))
            return 1;
        return 0;
    }

    // ---- per-frame input: nothing is read unless one of our own windows is open ----

    bool bMenuTickOn = false;

    void MenuTickStart()
    {
        if (!bMenuTickOn)
        {
            bMenuTickOn = true;
            System::SetTimer(this, n"SpTick", 0.02, true);
        }
    }

    void MenuTickStop()
    {
        if (bMenuTickOn && !bSetupOpen && !bHistOpen)
        {
            bMenuTickOn = false;
            System::ClearTimer(this, "SpTick");
        }
    }

    UFUNCTION()
    void SpTick()
    {
        // Timers faster than the frame rate run several times per frame; do the work once.
        float64 Now = Gameplay::GetRealTimeSeconds();
        if (Now == FrameStamp)
            return;
        FrameStamp = Now;
        APlayerController PC = Gameplay::GetPlayerController(0);
        if (PC == nullptr)
            return;

        if (bMainMenuWorld)
        {
            if (!bSetupOpen && !bHistOpen)
            {
                MenuTickStop();
                return;
            }
            bool kBack = PollKey(PC, EKeys::BackSpace, 6, false);
            bool kEsc = PollKey(PC, EKeys::Escape, 7, false);
            bool kClick = PollKey(PC, EKeys::LeftMouseButton, 10, false);
            if (bHistOpen)
            {
                HistUpdate(PC, kClick, kBack, kEsc);
                return;
            }
            PointerUpdate(kClick);
            if (!bSetupOpen)
                return;
            if (bNaming)
            {
                HandleNaming(PC, kBack, kEsc);
                return;
            }
            if (kBack || kEsc)
            {
                CloseSetup();
                return;
            }
            if (PollKey(PC, EKeys::Insert, 8, false))
            {
                SetAllInTab(true);
                RefreshSetup();
            }
            if (PollKey(PC, EKeys::Delete, 9, false))
            {
                SetAllInTab(false);
                RefreshSetup();
            }
            return;
        }

        // In a run: F8 is the only key we ever look at while our panel is closed.
        if (RunCache == nullptr || !(RunCache.bActive || bFinalShown))
            return;
        if (PollKey(PC, EKeys::F8, 0, false))
        {
            PanelScroll = 0;
            SetPanel(!bPanelOpen, !RunCache.bOrdered);
        }
        if (!bPanelOpen)
            return;
        if (PollKey(PC, EKeys::PageUp, 11, false))
            PanelScroll -= 10;
        if (PollKey(PC, EKeys::PageDown, 12, false))
            PanelScroll += 10;
        PanelScroll += WheelDir(PC) * 3;
        if (bWePaused || bFinalShown)
            PanelPointer(PollKey(PC, EKeys::LeftMouseButton, 10, false), PC);
        if (bPanelOpen && Now >= NextPanelDraw)
        {
            NextPanelDraw = Now + 0.1;
            RefreshPanel();
        }
    }

    void PanelPointer(bool bClick, APlayerController PC)
    {
        if (PanelMenu == nullptr)
            return;
        bool bDown = PC.IsInputKeyDown(EKeys::LeftMouseButton);
        FVector2D L = DragLocal(PanelDrag, 860.0, 740.0, bDown);
        if (bClick && InWindow(L, 860.0, 740.0))
        {
            if (InCloseBox(L, 860.0))
            {
                SetPanel(false);
                return;
            }
            DragBegin(PanelDrag, 860.0, 740.0, L);
        }
        DragPlace(PanelDrag, PanelMenu, 860.0, 740.0, 16.0);
    }

    // Level rows: painting. Press a row and drag over others to tick / untick a whole run of them in order.
    bool bPaint = false;
    float64 LastPaintTime = -10;
    bool bPaintOn = false;
    bool bPaintDirty = false;
    int PaintLast = -1;

    bool PathIn(FString Path)
    {
        if (Cfg.bPlaylist)
            return PlIndexOf(Path) >= 0;
        return !IsExcluded(Path);
    }

    // Sets one level in / out of the pool (or the playlist). Returns true when something changed.
    bool PathSet(FString Path, bool bOn)
    {
        if (Path == "" || PathIn(Path) == bOn)
            return false;
        if (Cfg.bPlaylist)
        {
            if (bOn)
                PlPaths.Add(Path);
            else
                PlPaths.RemoveAt(PlIndexOf(Path));
        }
        else if (bOn)
        {
            for (int i = 0; i < Cfg.Excluded.Num(); i++)
            {
                if (Cfg.Excluded[i] == Path)
                {
                    Cfg.Excluded.RemoveAt(i);
                    break;
                }
            }
        }
        else
            Cfg.Excluded.Add(Path);
        return true;
    }

    void PathsDone()
    {
        if (Cfg.bPlaylist)
            PlCommit();
        else
            SaveCfg();
        RefreshSetup();
    }

    FString MarkFor(FString Path)
    {
        if (Cfg.bPlaylist)
        {
            int At = PlIndexOf(Path);
            if (At < 0)
                return "[ ]";
            int Pos = At + 1;
            return Pos < 10 ? f"[ {Pos}]" : f"[{Pos}]";
        }
        return IsExcluded(Path) ? "[ ]" : "[x]";
    }

    void PointerUpdate(bool bClick)
    {
        if (SetupMenu == nullptr)
            return;
        APlayerController PCd = Gameplay::GetPlayerController(0);
        bool bDown = PCd != nullptr && PCd.IsInputKeyDown(EKeys::LeftMouseButton);
        FVector2D L = DragLocal(SetupDrag, PanelW, 900.0, bDown);
        DragPlace(SetupDrag, SetupMenu, PanelW, 900.0, 30.0);
        int Hit = -1;
        for (int i = 0; i < HitX.Num(); i++)
        {
            if (L.X >= HitX[i] && L.X <= HitX[i] + HitW[i] && L.Y >= HitY[i] && L.Y <= HitY[i] + HitH[i] && HitUsable(i))
            {
                Hit = i;
                break;
            }
        }
        if (Hit < 0 || SetupDrag.bOn)
            SetupMenu.SetBar(false, 0, 0, 0, 0);
        else
            SetupMenu.SetBar(true, HitX[Hit], HitY[Hit], HitW[Hit], HitH[Hit]);
        bool bSlot = Hit >= 13 && Hit <= 140;
        float64 Now = Gameplay::GetRealTimeSeconds();
        if (bClick && !SetupDrag.bOn)
        {
            if (bSlot)
            {
            }
            else if (Hit >= 0)
                SetupHit(Hit);
            else if (InCloseBox(L, PanelW))
                CloseSetup();
            else if (InWindow(L, PanelW, 900.0))
                DragBegin(SetupDrag, PanelW, 900.0, L);
        }
        if (bPaint)
        {
            if (Now - LastPaintTime > 20.0)
                SlotRelease();
            if (bPaint && bSlot && Hit != PaintLast)
            {
                int Step = Hit > PaintLast ? 1 : -1;
                bool bSameCol = Math::FloorToInt((Hit - 13) / 32.0) == Math::FloorToInt((PaintLast - 13) / 32.0);
                int From = bSameCol ? PaintLast + Step : Hit;
                bool bChanged = false;
                for (int Id = From; true; Id += Step)
                {
                    if (PathSet(SlotPath[Id - 13], bPaintOn))
                        bChanged = true;
                    if (Id == Hit)
                        break;
                }
                PaintLast = Hit;
                if (bChanged)
                {
                    bPaintDirty = true;
                    RefreshSetup();
                }
            }
        }
    }

    // ---- setup screen (main menu) ----

    bool IsExcluded(FString Path)
    {
        for (int i = 0; i < Cfg.Excluded.Num(); i++)
        {
            if (Cfg.Excluded[i] == Path)
                return true;
        }
        return false;
    }

    int IncludedCount()
    {
        TArray<FString> Pool = TabList();
        int N = 0;
        for (int i = 0; i < Pool.Num(); i++)
        {
            if (!IsExcluded(Pool[i]))
                N++;
        }
        return N;
    }

    // Racetrack / Credits00 only belong to runs that include the main levels (Main, All).
    bool EndsApply()
    {
        return Cfg.bPlaylist || Mode == 0 || Mode == 2;
    }

    int FixedCount()
    {
        if (!EndsApply())
            return 0;
        return (Cfg.bRacetrackFirst ? 1 : 0) + (Cfg.bCreditsLast ? 1 : 0);
    }

    int AvailableLevels()
    {
        int Extra = 0;
        if (EndsApply() && !Cfg.bRacetrackFirst && !IsExcluded(SpRacetrack()))
            Extra++;
        if (EndsApply() && !Cfg.bCreditsLast && !IsExcluded(SpCredits()))
            Extra++;
        return IncludedCount() + FixedCount() + Extra;
    }

    int PlaylistCount()
    {
        int Avail = AvailableLevels();
        if (Cfg.Length <= 0 || Cfg.Length > Avail)
            return Avail;
        return Cfg.Length;
    }

    // ---- setup screen: one column group per category (Main / B-sides / Other), controls on the right ----

    int Mode = 0;           // 0 Main, 1 B-sides, 2 All, 3 Other (incl. workshop)
    UTextBlock ModeMain;
    UTextBlock ModeBSide;
    UTextBlock ModeAll;
    UTextBlock ModeOther;
    UTextBlock PoolLabel;
    UTextBlock LenLabel;
    UTextBlock HistBtn;
    UTextBlock LenMinus;
    UTextBlock LenValue;
    UTextBlock LenPlus;
    UTextBlock PoolRace;
    UTextBlock PoolCred;
    UTextBlock TickRace;
    UTextBlock TickCred;
    UTextBlock StartSub;
    UTextBlock ModeShuf;
    UTextBlock ModeChal;
    UTextBlock ModePl;
    UTextBlock PlNameText;
    UTextBlock PlRename;
    UTextBlock PlNewT;
    UTextBlock PlDelT;
    UTextBlock PlAatT;
    UShufflePercentPlaylists Pls;
    TArray<FString> PlPaths;
    bool bNaming = false;
    FString NameBackup;
    TArray<FString> NameBuf;
    TArray<FKey> NameKeys;
    TArray<FString> NameChars;
    UTextBlock TierText;
    UTextBlock TierLabel;
    TArray<int> ChallengeTargets;
    TArray<UTextBlock> ListCells;     // 4 columns x 32 rows
    TArray<UTextBlock> HeadCells;     // one heading per column
    TArray<FString> SlotPath;
    TArray<int> SubCat;               // category shown in each column (-1 = none)
    TArray<bool> SubFirst;            // first column of its category (carries the clickable heading)
    float PanelW = 640;

    TArray<FString> CatList(int C)
    {
        if (C == 0)
            return SpMainMaps();
        if (C == 1)
            return SpBSideMaps();
        return SpOtherMaps();
    }

    // What a category shows: the main list carries Racetrack first and Credits00 last.
    TArray<FString> CatShown(int C)
    {
        TArray<FString> L;
        if (C == 0)
            L.Add(SpRacetrack());
        TArray<FString> A = CatList(C);
        for (int i = 0; i < A.Num(); i++)
            L.Add(A[i]);
        if (C == 0)
            L.Add(SpCredits());
        return L;
    }

    FString CatName(int C)
    {
        if (C == 0)
            return "MAIN";
        if (C == 1)
            return "B-SIDES";
        return "OTHER";
    }

    // Categories shown for the current mode, in column order.
    TArray<int> ModeCats()
    {
        TArray<int> L;
        if (Mode == 0)
            L.Add(0);
        else if (Mode == 1)
            L.Add(1);
        else if (Mode == 3)
            L.Add(2);
        else
        {
            L.Add(0);
            L.Add(1);
            L.Add(2);
        }
        return L;
    }

    // Levels in the current mode (what the shuffle draws from).
    TArray<FString> TabList()
    {
        TArray<FString> L;
        TArray<int> Cats = ModeCats();
        for (int c = 0; c < Cats.Num(); c++)
        {
            TArray<FString> A = CatList(Cats[c]);
            for (int i = 0; i < A.Num(); i++)
                L.Add(A[i]);
        }
        return L;
    }

    // Include / exclude every level in the current mode.
    void SetAllInTab(bool bInclude)
    {
        SetListIncluded(TabList(), bInclude);
    }

    void SetListIncluded(TArray<FString> L, bool bInclude)
    {
        for (int i = 0; i < L.Num(); i++)
        {
            int At = -1;
            for (int k = 0; k < Cfg.Excluded.Num(); k++)
            {
                if (Cfg.Excluded[k] == L[i])
                    At = k;
            }
            if (bInclude && At >= 0)
                Cfg.Excluded.RemoveAt(At);
            else if (!bInclude && At < 0)
                Cfg.Excluded.Add(L[i]);
        }
        SaveCfg();
    }

    void LayoutSlots()
    {
        while (SlotPath.Num() < 128)
            SlotPath.Add("");
        while (SubCat.Num() < 4)
            SubCat.Add(-1);
        while (SubFirst.Num() < 4)
            SubFirst.Add(false);
        for (int i = 0; i < 128; i++)
            SlotPath[i] = "";
        for (int i = 0; i < 4; i++)
        {
            SubCat[i] = -1;
            SubFirst[i] = false;
        }
        TArray<int> Cats = ModeCats();
        int Col = 0;
        for (int c = 0; c < Cats.Num(); c++)
        {
            TArray<FString> L = CatShown(Cats[c]);
            // A long category (Other + workshop maps) continues into further columns.
            int Need = 1;
            while (Need * 32 < L.Num())
                Need++;
            for (int k = 0; k < Need; k++)
            {
                if (Col >= 4)
                    break;
                SubCat[Col] = Cats[c];
                SubFirst[Col] = k == 0;
                for (int r = 0; r < 32; r++)
                {
                    int At = k * 32 + r;
                    if (At < L.Num())
                        SlotPath[Col * 32 + r] = L[At];
                }
                Col++;
            }
        }
        PanelW = 330 + Col * 300 + 10;
    }

    // Number of included levels in a category (and its size via OutTotal).
    int CatIncluded(int C, int& OutTotal)
    {
        TArray<FString> L = CatShown(C);
        int N = 0;
        for (int i = 0; i < L.Num(); i++)
        {
            bool bIn = (Cfg != nullptr && Cfg.bPlaylist) ? PlIndexOf(L[i]) >= 0 : !IsExcluded(L[i]);
            if (bIn)
                N++;
        }
        OutTotal = L.Num();
        return N;
    }

    TArray<float> HitX;
    TArray<float> HitY;
    TArray<float> HitW;
    TArray<float> HitH;
    float64 LastHitTime = -1;

    void RegHit(float X, float Y, float W, float H)
    {
        HitX.Add(X);
        HitY.Add(Y);
        HitW.Add(W);
        HitH.Add(H);
        SetupMenu.AddHit(X, Y, W, H);
    }

    bool HitUsable(int Id)
    {
        if (Id >= 9 && Id <= 12)
            return SubCat[Id - 9] >= 0 && SubFirst[Id - 9];
        if (Id >= 13 && Id <= 140)
            return SlotPath[Id - 13] != "";
        if (Id == 1 || Id == 2)
            return Cfg != nullptr && !Cfg.bChallenge && !Cfg.bPlaylist;
        if (Id == 151 || Id == 152)
            return false;
        if (Id == 3 || Id == 4)
            return Cfg != nullptr && !Cfg.bChallenge && EndsApply();
        if (Id == 143)
            return Cfg != nullptr && Cfg.bChallenge;
        if (Id >= 145 && Id <= 149)
            return Cfg != nullptr && Cfg.bPlaylist;
        return true;
    }

    void OpenSetup()
    {
        Cfg = LoadCfg();
        Stats = LoadStats();
        if (Cfg == nullptr)
            return;
        LoadPlaylists();
        Cfg.bChallenge = false;     // the setup screen always opens on SHUFFLE%
        Cfg.bPlaylist = false;
        bNaming = false;
        if (SetupMenu == nullptr)
        {
            SetupMenu = Cast<USpMenu>(WidgetBlueprint::CreateWidget(TSubclassOf<UUserWidget>(USpMenu::StaticClass()), Gameplay::GetPlayerController(0)));
            if (SetupMenu == nullptr)
                return;
            SetupMenu.ColX.Add(30);
            SetupMenu.ColX.Add(300);
            SetupMenu.ColX.Add(440);
            SetupMenu.ColX.Add(710);
            // Right-hand side of the screen, clear of the game's own menu column and logo.
            SetupMenu.Build(1540, 900, 1.0, 0);
            // Left column: mode, length, ticks, start.
            PoolLabel = SetupMenu.AddText(SetupMenu.Panel, "LEVEL POOL", 11, SpGrey(), 24, 104);
            ModeMain = SetupMenu.AddText(SetupMenu.Panel, "MAIN", 14, SpWhite(), 24, 130);
            ModeBSide = SetupMenu.AddText(SetupMenu.Panel, "B-SIDES", 14, SpWhite(), 100, 130);
            ModeAll = SetupMenu.AddText(SetupMenu.Panel, "ALL", 14, SpWhite(), 250, 130);
            ModeOther = SetupMenu.AddText(SetupMenu.Panel, "OTHER + WORKSHOP", 14, SpWhite(), 24, 158);
            LenLabel = SetupMenu.AddText(SetupMenu.Panel, "LENGTH", 11, SpGrey(), 24, 188);
            LenMinus = SetupMenu.AddText(SetupMenu.Panel, "[ - ]", 14, SpGold(), 24, 214);
            LenValue = SetupMenu.AddText(SetupMenu.Panel, "", 14, SpWhite(), 92, 214);
            LenPlus = SetupMenu.AddText(SetupMenu.Panel, "[ + ]", 14, SpGold(), 156, 214);
            PoolRace = SetupMenu.AddText(SetupMenu.Panel, "", 11, SpWhite(), 330, 781);
            PoolCred = SetupMenu.AddText(SetupMenu.Panel, "", 11, SpWhite(), 330, 802);
            TickRace = SetupMenu.AddText(SetupMenu.Panel, "", 14, SpWhite(), 24, 306);
            TickCred = SetupMenu.AddText(SetupMenu.Panel, "", 14, SpWhite(), 24, 334);
            SetupMenu.AddText(SetupMenu.Panel, "START", 24, SpGold(), 24, 380);
            StartSub = SetupMenu.AddText(SetupMenu.Panel, "", 12, SpGrey(), 24, 418);
            SetupMenu.AddText(SetupMenu.Panel, "GAME MODE", 11, SpGrey(), 24, 474);
            ModeShuf = SetupMenu.AddText(SetupMenu.Panel, "SHUFFLE%", 14, SpWhite(), 24, 500);
            ModeChal = SetupMenu.AddText(SetupMenu.Panel, "CHALLENGE", 14, SpWhite(), 24, 530);
            ModePl = SetupMenu.AddText(SetupMenu.Panel, "PLAYLIST", 14, SpWhite(), 24, 560);
            TierLabel = SetupMenu.AddText(SetupMenu.Panel, "", 11, SpGrey(), 24, 590);
            TierText = SetupMenu.AddText(SetupMenu.Panel, "", 14, SpWhite(), 24, 610);
            PlNameText = SetupMenu.AddText(SetupMenu.Panel, "", 14, SpWhite(), 24, 600);
            PlRename = SetupMenu.AddText(SetupMenu.Panel, "RENAME", 12, SpGold(), 24, 640);
            PlNewT = SetupMenu.AddText(SetupMenu.Panel, "NEW", 12, SpGold(), 130, 640);
            PlDelT = SetupMenu.AddText(SetupMenu.Panel, "DELETE", 12, SpGold(), 200, 640);
            PlAatT = SetupMenu.AddText(SetupMenu.Panel, "A.A.T PRESET", 12, SpGold(), 24, 676);
            HistBtn = SetupMenu.AddText(SetupMenu.Panel, "RUN HISTORY  >", 14, SpGold(), 24, 790);
            // Category columns: 3 columns of up to 31 rows.
            for (int k = 0; k < 4; k++)
                HeadCells.Add(SetupMenu.AddText(SetupMenu.Panel, "", 12, SpGold(), 330 + k * 300, 100));
            for (int k = 0; k < 4; k++)
            {
                for (int r = 0; r < 32; r++)
                    ListCells.Add(SetupMenu.AddText(SetupMenu.Panel, "", 11, SpWhite(), 330 + k * 300, 130 + r * 21));
            }
            // Click areas: 0 start, 1/2 length -/+, 3 racetrack, 4 credits, 5-7 mode, 8-10 headings, 11.. level slots.
            RegHit(14, 372, 280, 70);
            RegHit(16, 210, 60, 30);
            RegHit(148, 210, 60, 30);
            RegHit(14, 302, 290, 28);
            RegHit(14, 330, 290, 28);
            RegHit(14, 126, 66, 28);
            RegHit(92, 126, 146, 28);
            RegHit(242, 126, 60, 28);
            RegHit(14, 154, 300, 28);
            for (int k = 0; k < 4; k++)
                RegHit(324 + k * 300, 96, 294, 26);
            for (int k = 0; k < 4; k++)
            {
                for (int r = 0; r < 32; r++)
                    RegHit(324 + k * 300, 128 + r * 21, 294, 21);
            }
            RegHit(14, 496, 280, 28);
            RegHit(14, 526, 280, 28);
            RegHit(14, 584, 300, 54);
            RegHit(14, 556, 280, 28);
            RegHit(14, 596, 300, 28);
            RegHit(14, 636, 100, 26);
            RegHit(124, 636, 70, 26);
            RegHit(194, 636, 120, 26);
            RegHit(14, 672, 220, 26);
            RegHit(14, 786, 260, 28);
            RegHit(324, 779, 294, 21);
            RegHit(324, 800, 294, 21);
            BindHits();
            SetupMenu.AddToViewport(60);
            SetupMenu.SetBar(false, 0, 0, 0, 0);
        }
        bSetupOpen = true;
        SetupMenu.SetVisibility(ESlateVisibility::SelfHitTestInvisible);
        MenuTickStart();
        RefreshSetup();
    }

    void CloseSetup()
    {
        bSetupOpen = false;
        bPaint = false;
        if (SetupMenu != nullptr)
            SetupMenu.SetVisibility(ESlateVisibility::Collapsed);
        MenuTickStop();
    }

    void SetupHit(int Id)
    {
        if (Cfg == nullptr || !bSetupOpen)
            return;
        float64 HitNow = Gameplay::GetRealTimeSeconds();
        if (Id >= 13 && Id <= 140)
        {
            // Fallback for a plain click if the polled press was not seen: toggle the level once.
            if (HitNow - LastPaintTime < 0.8 || bPaint || !HitUsable(Id))
                return;
            LastPaintTime = HitNow;
            PathSet(SlotPath[Id - 13], !PathIn(SlotPath[Id - 13]));
            PathsDone();
            return;
        }
        if (HitNow - LastHitTime < 0.2)
            return;
        LastHitTime = HitNow;
        if (!HitUsable(Id))
            return;
        if (Id == 0)
        {
            CloseSetup();
            OnStartPressed();
            return;
        }
        if (Id == 1 || Id == 2)
        {
            int Avail = AvailableLevels();
            if (Id == 2)
            {
                if (Cfg.Length <= 0)
                    Cfg.Length = Avail > 3 ? 3 : 0;
                else
                {
                    Cfg.Length++;
                    if (Cfg.Length >= Avail)
                        Cfg.Length = 0;
                }
            }
            else
            {
                if (Cfg.Length <= 0)
                    Cfg.Length = Avail > 3 ? Avail - 1 : 0;
                else if (Cfg.Length > 3)
                    Cfg.Length--;
                else
                    Cfg.Length = 0;
            }
        }
        else if (Id == 3)
        {
            Cfg.bRacetrackFirst = !Cfg.bRacetrackFirst;
            if (Cfg.bPlaylist)
                PlCommit();
        }
        else if (Id == 4)
        {
            Cfg.bCreditsLast = !Cfg.bCreditsLast;
            if (Cfg.bPlaylist)
                PlCommit();
        }
        else if (Id == 141)
        {
            Cfg.bChallenge = false;
            Cfg.bPlaylist = false;
            bNaming = false;
        }
        else if (Id == 142)
        {
            Cfg.bChallenge = true;
            Cfg.bPlaylist = false;
            bNaming = false;
        }
        else if (Id == 144)
        {
            Cfg.bPlaylist = true;
            Cfg.bChallenge = false;
            PlEnter();
        }
        else if (Id >= 145 && Id <= 149)
            PlAction(Id);
        else if (Id == 150)
        {
            CloseSetup();
            OpenHistory();
            return;
        }
        else if (Id == 143)
            Cfg.Tier = (Cfg.Tier + 1) % 3;
        else if (Id >= 5 && Id <= 8)
        {
            Mode = Id - 5;
            // ALL ticks everything.
            if (Mode == 2)
                Cfg.Excluded.Empty();
            // A playlist only holds levels from the pool in view: picks from categories that are no longer
            // shown are dropped, so they cannot sit unseen at the front of the order.
            if (Cfg.bPlaylist)
                PlDropOutsidePool();
        }
        else if (Id >= 9 && Id <= 12)
        {
            int C = SubCat[Id - 9];
            int Total = 0;
            int In = CatIncluded(C, Total);
            if (Cfg.bPlaylist)
                PlSetList(CatShown(C), In < Total);
            else
                SetListIncluded(CatShown(C), In < Total);
        }
        else if (Id == 151 || Id == 152)
        {
            FString EndPath = Id == 151 ? SpRacetrack() : SpCredits();
            PathSet(EndPath, !PathIn(EndPath));
            PathsDone();
            return;
        }
        SaveCfg();
        RefreshSetup();
    }

    FString Box(bool bOn)
    {
        return bOn ? "[x]" : "[ ]";
    }

    void RefreshSetup()
    {
        if (SetupMenu == nullptr || Cfg == nullptr || ListCells.Num() < 128)
            return;
        LayoutSlots();
        int Total = PlaylistCount();
        SetupMenu.SetLine(SetupMenu.Title, Cfg.bChallenge ? "SHUFFLE% CHALLENGE" : (Cfg.bPlaylist ? "SHUFFLE% PLAYLIST" : "SHUFFLE%"), SpWhite());
        if (Cfg.bPlaylist)
            SetupMenu.SetLine(SetupMenu.Subtitle, "Click levels in your order. Never paused.", SpGrey());
        else if (Cfg.bChallenge)
            SetupMenu.SetLine(SetupMenu.Subtitle, "5 random levels. Beat the target total.", SpGrey());
        else
            SetupMenu.SetLine(SetupMenu.Subtitle, f"{Total} levels, random order.", SpGrey());
        SetupMenu.SetLine(ModeShuf, "SHUFFLE%", (Cfg.bChallenge || Cfg.bPlaylist) ? SpGrey() : SpGold());
        SetupMenu.SetLine(ModePl, "PLAYLIST", Cfg.bPlaylist ? SpGold() : SpGrey());
        RefreshPlaylistUi();
        SetupMenu.SetLine(ModeChal, "CHALLENGE", Cfg.bChallenge ? SpGold() : SpGrey());
        FString TierName = Cfg.Tier == 0 ? "Chill +8-12%" : (Cfg.Tier == 2 ? "Hard +0-2%" : "Normal +3-6%");
        SetupMenu.SetLine(TierText, Cfg.bChallenge ? TierName : "", SpWhite());
        SetupMenu.SetLine(TierLabel, Cfg.bChallenge ? "TARGET MARGIN (click)" : "", SpGrey());
        SetupMenu.SetLine(ModeMain, "MAIN", Mode == 0 ? SpGold() : SpGrey());
        SetupMenu.SetLine(ModeBSide, "B-SIDES", Mode == 1 ? SpGold() : SpGrey());
        SetupMenu.SetLine(ModeAll, "ALL", Mode == 2 ? SpGold() : SpGrey());
        SetupMenu.SetLine(ModeOther, "OTHER + WORKSHOP", Mode == 3 ? SpGold() : SpGrey());
        FString L = Cfg.Length <= 0 ? "Full" : f"{Cfg.Length}";
        bool bShuf = !Cfg.bChallenge && !Cfg.bPlaylist;
        SetupMenu.SetLine(LenLabel, bShuf ? "LENGTH" : "", SpGrey());
        SetupMenu.SetLine(LenMinus, bShuf ? "[ - ]" : "", SpGold());
        SetupMenu.SetLine(LenPlus, bShuf ? "[ + ]" : "", SpGold());
        SetupMenu.SetLine(LenValue, bShuf ? L : "", SpWhite());
        FString R = Box(Cfg.bRacetrackFirst);
        FString C = Box(Cfg.bCreditsLast);
        SetupMenu.SetLine(TickRace, (Cfg.bChallenge || !EndsApply()) ? "" : f"{R}  Racetrack first", Cfg.bRacetrackFirst ? SpGreen() : SpGrey());
        SetupMenu.SetLine(TickCred, (Cfg.bChallenge || !EndsApply()) ? "" : f"{C}  End with Credits", Cfg.bCreditsLast ? SpGreen() : SpGrey());
        int PlCount = PlPaths.Num() + FixedCount();
        SetupMenu.SetLine(StartSub, Cfg.bChallenge ? "challenge, 5 levels" : (Cfg.bPlaylist ? f"playlist, {PlCount} levels" : f"{Total} levels"), SpGrey());
        for (int k = 0; k < 4; k++)
        {
            FString Head = "";
            if (SubCat[k] >= 0 && !SubFirst[k])
                Head = "(more)";
            else if (SubCat[k] >= 0)
            {
                int CatTotal = 0;
                int In = CatIncluded(SubCat[k], CatTotal);
                FString Mark = In == CatTotal ? "[x]" : (In == 0 ? "[ ]" : "[-]");
                FString Name = CatName(SubCat[k]);
                Head = f"{Mark} {Name} ({In}/{CatTotal})";
            }
            SetupMenu.SetLine(HeadCells[k], Head, SpGold());
        }
        for (int i = 0; i < 128; i++)
        {
            FString Path = SlotPath[i];
            if (Path == "")
            {
                SetupMenu.SetLine(ListCells[i], "", SpWhite());
                continue;
            }
            bool bIn = PathIn(Path);
            FString Mark = MarkFor(Path);
            FString Nm = SpPretty(Path);
            SetupMenu.SetLine(ListCells[i], f"{Mark} {Nm}", bIn ? SpWhite() : SpGrey());
        }
        SetupMenu.Resize(PanelW);
        DragPlace(SetupDrag, SetupMenu, PanelW, 900.0, 30.0);
        FString RaceMark = MarkFor(SpRacetrack());
        FString CredMark = MarkFor(SpCredits());
        FString RaceName = SpPretty(SpRacetrack());
        FString CredName = SpPretty(SpCredits());
        // Controls that do not apply to the current mode must not sit on top of the ones that do.
        for (int h = 0; h < SetupMenu.Hits.Num(); h++)
            SetupMenu.Hits[h].SetVisibility(HitUsable(h) ? ESlateVisibility::Visible : ESlateVisibility::Collapsed);
        SetupMenu.SetLine(PoolRace, "", SpWhite());
        SetupMenu.SetLine(PoolCred, "", SpWhite());
        SetupMenu.SetLine(SetupMenu.Footer, "Click a level or a heading to tick / untick.", SpGrey());
        SetupMenu.SetLine(SetupMenu.Footer2, "Ins: all on  Del: all off  Esc: close", SpGrey());
    }

    UFUNCTION()
    void Hit0() { SetupHit(0); }

    UFUNCTION()
    void Hit1() { SetupHit(1); }

    UFUNCTION()
    void Hit2() { SetupHit(2); }

    UFUNCTION()
    void Hit3() { SetupHit(3); }

    UFUNCTION()
    void Hit4() { SetupHit(4); }

    UFUNCTION()
    void Hit5() { SetupHit(5); }

    UFUNCTION()
    void Hit6() { SetupHit(6); }

    UFUNCTION()
    void Hit7() { SetupHit(7); }

    UFUNCTION()
    void Hit8() { SetupHit(8); }

    UFUNCTION()
    void Hit9() { SetupHit(9); }

    UFUNCTION()
    void Hit10() { SetupHit(10); }

    UFUNCTION()
    void Hit11() { SetupHit(11); }

    UFUNCTION()
    void Hit12() { SetupHit(12); }

    UFUNCTION()
    void Hit13() { SetupHit(13); }

    UFUNCTION()
    void Hit14() { SetupHit(14); }

    UFUNCTION()
    void Hit15() { SetupHit(15); }

    UFUNCTION()
    void Hit16() { SetupHit(16); }

    UFUNCTION()
    void Hit17() { SetupHit(17); }

    UFUNCTION()
    void Hit18() { SetupHit(18); }

    UFUNCTION()
    void Hit19() { SetupHit(19); }

    UFUNCTION()
    void Hit20() { SetupHit(20); }

    UFUNCTION()
    void Hit21() { SetupHit(21); }

    UFUNCTION()
    void Hit22() { SetupHit(22); }

    UFUNCTION()
    void Hit23() { SetupHit(23); }

    UFUNCTION()
    void Hit24() { SetupHit(24); }

    UFUNCTION()
    void Hit25() { SetupHit(25); }

    UFUNCTION()
    void Hit26() { SetupHit(26); }

    UFUNCTION()
    void Hit27() { SetupHit(27); }

    UFUNCTION()
    void Hit28() { SetupHit(28); }

    UFUNCTION()
    void Hit29() { SetupHit(29); }

    UFUNCTION()
    void Hit30() { SetupHit(30); }

    UFUNCTION()
    void Hit31() { SetupHit(31); }

    UFUNCTION()
    void Hit32() { SetupHit(32); }

    UFUNCTION()
    void Hit33() { SetupHit(33); }

    UFUNCTION()
    void Hit34() { SetupHit(34); }

    UFUNCTION()
    void Hit35() { SetupHit(35); }

    UFUNCTION()
    void Hit36() { SetupHit(36); }

    UFUNCTION()
    void Hit37() { SetupHit(37); }

    UFUNCTION()
    void Hit38() { SetupHit(38); }

    UFUNCTION()
    void Hit39() { SetupHit(39); }

    UFUNCTION()
    void Hit40() { SetupHit(40); }

    UFUNCTION()
    void Hit41() { SetupHit(41); }

    UFUNCTION()
    void Hit42() { SetupHit(42); }

    UFUNCTION()
    void Hit43() { SetupHit(43); }

    UFUNCTION()
    void Hit44() { SetupHit(44); }

    UFUNCTION()
    void Hit45() { SetupHit(45); }

    UFUNCTION()
    void Hit46() { SetupHit(46); }

    UFUNCTION()
    void Hit47() { SetupHit(47); }

    UFUNCTION()
    void Hit48() { SetupHit(48); }

    UFUNCTION()
    void Hit49() { SetupHit(49); }

    UFUNCTION()
    void Hit50() { SetupHit(50); }

    UFUNCTION()
    void Hit51() { SetupHit(51); }

    UFUNCTION()
    void Hit52() { SetupHit(52); }

    UFUNCTION()
    void Hit53() { SetupHit(53); }

    UFUNCTION()
    void Hit54() { SetupHit(54); }

    UFUNCTION()
    void Hit55() { SetupHit(55); }

    UFUNCTION()
    void Hit56() { SetupHit(56); }

    UFUNCTION()
    void Hit57() { SetupHit(57); }

    UFUNCTION()
    void Hit58() { SetupHit(58); }

    UFUNCTION()
    void Hit59() { SetupHit(59); }

    UFUNCTION()
    void Hit60() { SetupHit(60); }

    UFUNCTION()
    void Hit61() { SetupHit(61); }

    UFUNCTION()
    void Hit62() { SetupHit(62); }

    UFUNCTION()
    void Hit63() { SetupHit(63); }

    UFUNCTION()
    void Hit64() { SetupHit(64); }

    UFUNCTION()
    void Hit65() { SetupHit(65); }

    UFUNCTION()
    void Hit66() { SetupHit(66); }

    UFUNCTION()
    void Hit67() { SetupHit(67); }

    UFUNCTION()
    void Hit68() { SetupHit(68); }

    UFUNCTION()
    void Hit69() { SetupHit(69); }

    UFUNCTION()
    void Hit70() { SetupHit(70); }

    UFUNCTION()
    void Hit71() { SetupHit(71); }

    UFUNCTION()
    void Hit72() { SetupHit(72); }

    UFUNCTION()
    void Hit73() { SetupHit(73); }

    UFUNCTION()
    void Hit74() { SetupHit(74); }

    UFUNCTION()
    void Hit75() { SetupHit(75); }

    UFUNCTION()
    void Hit76() { SetupHit(76); }

    UFUNCTION()
    void Hit77() { SetupHit(77); }

    UFUNCTION()
    void Hit78() { SetupHit(78); }

    UFUNCTION()
    void Hit79() { SetupHit(79); }

    UFUNCTION()
    void Hit80() { SetupHit(80); }

    UFUNCTION()
    void Hit81() { SetupHit(81); }

    UFUNCTION()
    void Hit82() { SetupHit(82); }

    UFUNCTION()
    void Hit83() { SetupHit(83); }

    UFUNCTION()
    void Hit84() { SetupHit(84); }

    UFUNCTION()
    void Hit85() { SetupHit(85); }

    UFUNCTION()
    void Hit86() { SetupHit(86); }

    UFUNCTION()
    void Hit87() { SetupHit(87); }

    UFUNCTION()
    void Hit88() { SetupHit(88); }

    UFUNCTION()
    void Hit89() { SetupHit(89); }

    UFUNCTION()
    void Hit90() { SetupHit(90); }

    UFUNCTION()
    void Hit91() { SetupHit(91); }

    UFUNCTION()
    void Hit92() { SetupHit(92); }

    UFUNCTION()
    void Hit93() { SetupHit(93); }

    UFUNCTION()
    void Hit94() { SetupHit(94); }

    UFUNCTION()
    void Hit95() { SetupHit(95); }

    UFUNCTION()
    void Hit96() { SetupHit(96); }

    UFUNCTION()
    void Hit97() { SetupHit(97); }

    UFUNCTION()
    void Hit98() { SetupHit(98); }

    UFUNCTION()
    void Hit99() { SetupHit(99); }

    UFUNCTION()
    void Hit100() { SetupHit(100); }

    UFUNCTION()
    void Hit101() { SetupHit(101); }

    UFUNCTION()
    void Hit102() { SetupHit(102); }

    UFUNCTION()
    void Hit103() { SetupHit(103); }

    UFUNCTION()
    void Hit104() { SetupHit(104); }

    UFUNCTION()
    void Hit105() { SetupHit(105); }

    UFUNCTION()
    void Hit106() { SetupHit(106); }

    UFUNCTION()
    void Hit107() { SetupHit(107); }

    UFUNCTION()
    void Hit108() { SetupHit(108); }

    UFUNCTION()
    void Hit109() { SetupHit(109); }

    UFUNCTION()
    void Hit110() { SetupHit(110); }

    UFUNCTION()
    void Hit111() { SetupHit(111); }

    UFUNCTION()
    void Hit112() { SetupHit(112); }

    UFUNCTION()
    void Hit113() { SetupHit(113); }

    UFUNCTION()
    void Hit114() { SetupHit(114); }

    UFUNCTION()
    void Hit115() { SetupHit(115); }

    UFUNCTION()
    void Hit116() { SetupHit(116); }

    UFUNCTION()
    void Hit117() { SetupHit(117); }

    UFUNCTION()
    void Hit118() { SetupHit(118); }

    UFUNCTION()
    void Hit119() { SetupHit(119); }

    UFUNCTION()
    void Hit120() { SetupHit(120); }

    UFUNCTION()
    void Hit121() { SetupHit(121); }

    UFUNCTION()
    void Hit122() { SetupHit(122); }

    UFUNCTION()
    void Hit123() { SetupHit(123); }

    UFUNCTION()
    void Hit124() { SetupHit(124); }

    UFUNCTION()
    void Hit125() { SetupHit(125); }

    UFUNCTION()
    void Hit126() { SetupHit(126); }

    UFUNCTION()
    void Hit127() { SetupHit(127); }

    UFUNCTION()
    void Hit128() { SetupHit(128); }

    UFUNCTION()
    void Hit129() { SetupHit(129); }

    UFUNCTION()
    void Hit130() { SetupHit(130); }

    UFUNCTION()
    void Hit131() { SetupHit(131); }

    UFUNCTION()
    void Hit132() { SetupHit(132); }

    UFUNCTION()
    void Hit133() { SetupHit(133); }

    UFUNCTION()
    void Hit134() { SetupHit(134); }

    UFUNCTION()
    void Hit135() { SetupHit(135); }

    UFUNCTION()
    void Hit136() { SetupHit(136); }

    UFUNCTION()
    void Hit141() { SetupHit(141); }

    UFUNCTION()
    void Hit142() { SetupHit(142); }

    UFUNCTION()
    void Hit143() { SetupHit(143); }

    UFUNCTION()
    void Hit144() { SetupHit(144); }

    UFUNCTION()
    void Hit145() { SetupHit(145); }

    UFUNCTION()
    void Hit146() { SetupHit(146); }

    UFUNCTION()
    void Hit147() { SetupHit(147); }

    UFUNCTION()
    void Hit148() { SetupHit(148); }

    UFUNCTION()
    void Hit149() { SetupHit(149); }

    UFUNCTION()
    void Hit150() { SetupHit(150); }

    UFUNCTION()
    void Hit151() { SetupHit(151); }

    UFUNCTION()
    void Hit152() { SetupHit(152); }


    void SlotPress(int Id)
    {
        if (Cfg == nullptr || !bSetupOpen || bPaint || SetupDrag.bOn || !HitUsable(Id))
            return;
        float64 Now = Gameplay::GetRealTimeSeconds();
        bPaint = true;
        LastPaintTime = Now;
        PaintLast = Id;
        bPaintOn = !PathIn(SlotPath[Id - 13]);
        bPaintDirty = PathSet(SlotPath[Id - 13], bPaintOn);
        if (bPaintDirty)
            RefreshSetup();
    }

    UFUNCTION()
    void SlotRelease()
    {
        if (!bPaint)
            return;
        bPaint = false;
        LastPaintTime = Gameplay::GetRealTimeSeconds();
        LastHitTime = LastPaintTime;
        if (bPaintDirty)
            PathsDone();
        bPaintDirty = false;
    }

    UFUNCTION()
    void HitP13() { SlotPress(13); }

    UFUNCTION()
    void HitP14() { SlotPress(14); }

    UFUNCTION()
    void HitP15() { SlotPress(15); }

    UFUNCTION()
    void HitP16() { SlotPress(16); }

    UFUNCTION()
    void HitP17() { SlotPress(17); }

    UFUNCTION()
    void HitP18() { SlotPress(18); }

    UFUNCTION()
    void HitP19() { SlotPress(19); }

    UFUNCTION()
    void HitP20() { SlotPress(20); }

    UFUNCTION()
    void HitP21() { SlotPress(21); }

    UFUNCTION()
    void HitP22() { SlotPress(22); }

    UFUNCTION()
    void HitP23() { SlotPress(23); }

    UFUNCTION()
    void HitP24() { SlotPress(24); }

    UFUNCTION()
    void HitP25() { SlotPress(25); }

    UFUNCTION()
    void HitP26() { SlotPress(26); }

    UFUNCTION()
    void HitP27() { SlotPress(27); }

    UFUNCTION()
    void HitP28() { SlotPress(28); }

    UFUNCTION()
    void HitP29() { SlotPress(29); }

    UFUNCTION()
    void HitP30() { SlotPress(30); }

    UFUNCTION()
    void HitP31() { SlotPress(31); }

    UFUNCTION()
    void HitP32() { SlotPress(32); }

    UFUNCTION()
    void HitP33() { SlotPress(33); }

    UFUNCTION()
    void HitP34() { SlotPress(34); }

    UFUNCTION()
    void HitP35() { SlotPress(35); }

    UFUNCTION()
    void HitP36() { SlotPress(36); }

    UFUNCTION()
    void HitP37() { SlotPress(37); }

    UFUNCTION()
    void HitP38() { SlotPress(38); }

    UFUNCTION()
    void HitP39() { SlotPress(39); }

    UFUNCTION()
    void HitP40() { SlotPress(40); }

    UFUNCTION()
    void HitP41() { SlotPress(41); }

    UFUNCTION()
    void HitP42() { SlotPress(42); }

    UFUNCTION()
    void HitP43() { SlotPress(43); }

    UFUNCTION()
    void HitP44() { SlotPress(44); }

    UFUNCTION()
    void HitP45() { SlotPress(45); }

    UFUNCTION()
    void HitP46() { SlotPress(46); }

    UFUNCTION()
    void HitP47() { SlotPress(47); }

    UFUNCTION()
    void HitP48() { SlotPress(48); }

    UFUNCTION()
    void HitP49() { SlotPress(49); }

    UFUNCTION()
    void HitP50() { SlotPress(50); }

    UFUNCTION()
    void HitP51() { SlotPress(51); }

    UFUNCTION()
    void HitP52() { SlotPress(52); }

    UFUNCTION()
    void HitP53() { SlotPress(53); }

    UFUNCTION()
    void HitP54() { SlotPress(54); }

    UFUNCTION()
    void HitP55() { SlotPress(55); }

    UFUNCTION()
    void HitP56() { SlotPress(56); }

    UFUNCTION()
    void HitP57() { SlotPress(57); }

    UFUNCTION()
    void HitP58() { SlotPress(58); }

    UFUNCTION()
    void HitP59() { SlotPress(59); }

    UFUNCTION()
    void HitP60() { SlotPress(60); }

    UFUNCTION()
    void HitP61() { SlotPress(61); }

    UFUNCTION()
    void HitP62() { SlotPress(62); }

    UFUNCTION()
    void HitP63() { SlotPress(63); }

    UFUNCTION()
    void HitP64() { SlotPress(64); }

    UFUNCTION()
    void HitP65() { SlotPress(65); }

    UFUNCTION()
    void HitP66() { SlotPress(66); }

    UFUNCTION()
    void HitP67() { SlotPress(67); }

    UFUNCTION()
    void HitP68() { SlotPress(68); }

    UFUNCTION()
    void HitP69() { SlotPress(69); }

    UFUNCTION()
    void HitP70() { SlotPress(70); }

    UFUNCTION()
    void HitP71() { SlotPress(71); }

    UFUNCTION()
    void HitP72() { SlotPress(72); }

    UFUNCTION()
    void HitP73() { SlotPress(73); }

    UFUNCTION()
    void HitP74() { SlotPress(74); }

    UFUNCTION()
    void HitP75() { SlotPress(75); }

    UFUNCTION()
    void HitP76() { SlotPress(76); }

    UFUNCTION()
    void HitP77() { SlotPress(77); }

    UFUNCTION()
    void HitP78() { SlotPress(78); }

    UFUNCTION()
    void HitP79() { SlotPress(79); }

    UFUNCTION()
    void HitP80() { SlotPress(80); }

    UFUNCTION()
    void HitP81() { SlotPress(81); }

    UFUNCTION()
    void HitP82() { SlotPress(82); }

    UFUNCTION()
    void HitP83() { SlotPress(83); }

    UFUNCTION()
    void HitP84() { SlotPress(84); }

    UFUNCTION()
    void HitP85() { SlotPress(85); }

    UFUNCTION()
    void HitP86() { SlotPress(86); }

    UFUNCTION()
    void HitP87() { SlotPress(87); }

    UFUNCTION()
    void HitP88() { SlotPress(88); }

    UFUNCTION()
    void HitP89() { SlotPress(89); }

    UFUNCTION()
    void HitP90() { SlotPress(90); }

    UFUNCTION()
    void HitP91() { SlotPress(91); }

    UFUNCTION()
    void HitP92() { SlotPress(92); }

    UFUNCTION()
    void HitP93() { SlotPress(93); }

    UFUNCTION()
    void HitP94() { SlotPress(94); }

    UFUNCTION()
    void HitP95() { SlotPress(95); }

    UFUNCTION()
    void HitP96() { SlotPress(96); }

    UFUNCTION()
    void HitP97() { SlotPress(97); }

    UFUNCTION()
    void HitP98() { SlotPress(98); }

    UFUNCTION()
    void HitP99() { SlotPress(99); }

    UFUNCTION()
    void HitP100() { SlotPress(100); }

    UFUNCTION()
    void HitP101() { SlotPress(101); }

    UFUNCTION()
    void HitP102() { SlotPress(102); }

    UFUNCTION()
    void HitP103() { SlotPress(103); }

    UFUNCTION()
    void HitP104() { SlotPress(104); }

    UFUNCTION()
    void HitP105() { SlotPress(105); }

    UFUNCTION()
    void HitP106() { SlotPress(106); }

    UFUNCTION()
    void HitP107() { SlotPress(107); }

    UFUNCTION()
    void HitP108() { SlotPress(108); }

    UFUNCTION()
    void HitP109() { SlotPress(109); }

    UFUNCTION()
    void HitP110() { SlotPress(110); }

    UFUNCTION()
    void HitP111() { SlotPress(111); }

    UFUNCTION()
    void HitP112() { SlotPress(112); }

    UFUNCTION()
    void HitP113() { SlotPress(113); }

    UFUNCTION()
    void HitP114() { SlotPress(114); }

    UFUNCTION()
    void HitP115() { SlotPress(115); }

    UFUNCTION()
    void HitP116() { SlotPress(116); }

    UFUNCTION()
    void HitP117() { SlotPress(117); }

    UFUNCTION()
    void HitP118() { SlotPress(118); }

    UFUNCTION()
    void HitP119() { SlotPress(119); }

    UFUNCTION()
    void HitP120() { SlotPress(120); }

    UFUNCTION()
    void HitP121() { SlotPress(121); }

    UFUNCTION()
    void HitP122() { SlotPress(122); }

    UFUNCTION()
    void HitP123() { SlotPress(123); }

    UFUNCTION()
    void HitP124() { SlotPress(124); }

    UFUNCTION()
    void HitP125() { SlotPress(125); }

    UFUNCTION()
    void HitP126() { SlotPress(126); }

    UFUNCTION()
    void HitP127() { SlotPress(127); }

    UFUNCTION()
    void HitP128() { SlotPress(128); }

    UFUNCTION()
    void HitP129() { SlotPress(129); }

    UFUNCTION()
    void HitP130() { SlotPress(130); }

    UFUNCTION()
    void HitP131() { SlotPress(131); }

    UFUNCTION()
    void HitP132() { SlotPress(132); }

    UFUNCTION()
    void HitP133() { SlotPress(133); }

    UFUNCTION()
    void HitP134() { SlotPress(134); }

    UFUNCTION()
    void HitP135() { SlotPress(135); }

    UFUNCTION()
    void HitP136() { SlotPress(136); }


    UFUNCTION()
    void Hit137() { SetupHit(137); }

    UFUNCTION()
    void HitP137() { SlotPress(137); }

    UFUNCTION()
    void Hit138() { SetupHit(138); }

    UFUNCTION()
    void HitP138() { SlotPress(138); }

    UFUNCTION()
    void Hit139() { SetupHit(139); }

    UFUNCTION()
    void HitP139() { SlotPress(139); }

    UFUNCTION()
    void Hit140() { SetupHit(140); }

    UFUNCTION()
    void HitP140() { SlotPress(140); }

    void BindHits()
    {
        SetupMenu.Hits[137].OnPressed.AddUFunction(this, n"HitP137");
        SetupMenu.Hits[137].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[137].OnClicked.AddUFunction(this, n"Hit137");
        SetupMenu.Hits[138].OnPressed.AddUFunction(this, n"HitP138");
        SetupMenu.Hits[138].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[138].OnClicked.AddUFunction(this, n"Hit138");
        SetupMenu.Hits[139].OnPressed.AddUFunction(this, n"HitP139");
        SetupMenu.Hits[139].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[139].OnClicked.AddUFunction(this, n"Hit139");
        SetupMenu.Hits[140].OnPressed.AddUFunction(this, n"HitP140");
        SetupMenu.Hits[140].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[140].OnClicked.AddUFunction(this, n"Hit140");
        SetupMenu.Hits[13].OnPressed.AddUFunction(this, n"HitP13");
        SetupMenu.Hits[13].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[14].OnPressed.AddUFunction(this, n"HitP14");
        SetupMenu.Hits[14].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[15].OnPressed.AddUFunction(this, n"HitP15");
        SetupMenu.Hits[15].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[16].OnPressed.AddUFunction(this, n"HitP16");
        SetupMenu.Hits[16].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[17].OnPressed.AddUFunction(this, n"HitP17");
        SetupMenu.Hits[17].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[18].OnPressed.AddUFunction(this, n"HitP18");
        SetupMenu.Hits[18].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[19].OnPressed.AddUFunction(this, n"HitP19");
        SetupMenu.Hits[19].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[20].OnPressed.AddUFunction(this, n"HitP20");
        SetupMenu.Hits[20].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[21].OnPressed.AddUFunction(this, n"HitP21");
        SetupMenu.Hits[21].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[22].OnPressed.AddUFunction(this, n"HitP22");
        SetupMenu.Hits[22].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[23].OnPressed.AddUFunction(this, n"HitP23");
        SetupMenu.Hits[23].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[24].OnPressed.AddUFunction(this, n"HitP24");
        SetupMenu.Hits[24].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[25].OnPressed.AddUFunction(this, n"HitP25");
        SetupMenu.Hits[25].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[26].OnPressed.AddUFunction(this, n"HitP26");
        SetupMenu.Hits[26].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[27].OnPressed.AddUFunction(this, n"HitP27");
        SetupMenu.Hits[27].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[28].OnPressed.AddUFunction(this, n"HitP28");
        SetupMenu.Hits[28].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[29].OnPressed.AddUFunction(this, n"HitP29");
        SetupMenu.Hits[29].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[30].OnPressed.AddUFunction(this, n"HitP30");
        SetupMenu.Hits[30].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[31].OnPressed.AddUFunction(this, n"HitP31");
        SetupMenu.Hits[31].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[32].OnPressed.AddUFunction(this, n"HitP32");
        SetupMenu.Hits[32].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[33].OnPressed.AddUFunction(this, n"HitP33");
        SetupMenu.Hits[33].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[34].OnPressed.AddUFunction(this, n"HitP34");
        SetupMenu.Hits[34].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[35].OnPressed.AddUFunction(this, n"HitP35");
        SetupMenu.Hits[35].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[36].OnPressed.AddUFunction(this, n"HitP36");
        SetupMenu.Hits[36].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[37].OnPressed.AddUFunction(this, n"HitP37");
        SetupMenu.Hits[37].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[38].OnPressed.AddUFunction(this, n"HitP38");
        SetupMenu.Hits[38].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[39].OnPressed.AddUFunction(this, n"HitP39");
        SetupMenu.Hits[39].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[40].OnPressed.AddUFunction(this, n"HitP40");
        SetupMenu.Hits[40].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[41].OnPressed.AddUFunction(this, n"HitP41");
        SetupMenu.Hits[41].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[42].OnPressed.AddUFunction(this, n"HitP42");
        SetupMenu.Hits[42].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[43].OnPressed.AddUFunction(this, n"HitP43");
        SetupMenu.Hits[43].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[44].OnPressed.AddUFunction(this, n"HitP44");
        SetupMenu.Hits[44].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[45].OnPressed.AddUFunction(this, n"HitP45");
        SetupMenu.Hits[45].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[46].OnPressed.AddUFunction(this, n"HitP46");
        SetupMenu.Hits[46].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[47].OnPressed.AddUFunction(this, n"HitP47");
        SetupMenu.Hits[47].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[48].OnPressed.AddUFunction(this, n"HitP48");
        SetupMenu.Hits[48].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[49].OnPressed.AddUFunction(this, n"HitP49");
        SetupMenu.Hits[49].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[50].OnPressed.AddUFunction(this, n"HitP50");
        SetupMenu.Hits[50].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[51].OnPressed.AddUFunction(this, n"HitP51");
        SetupMenu.Hits[51].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[52].OnPressed.AddUFunction(this, n"HitP52");
        SetupMenu.Hits[52].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[53].OnPressed.AddUFunction(this, n"HitP53");
        SetupMenu.Hits[53].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[54].OnPressed.AddUFunction(this, n"HitP54");
        SetupMenu.Hits[54].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[55].OnPressed.AddUFunction(this, n"HitP55");
        SetupMenu.Hits[55].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[56].OnPressed.AddUFunction(this, n"HitP56");
        SetupMenu.Hits[56].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[57].OnPressed.AddUFunction(this, n"HitP57");
        SetupMenu.Hits[57].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[58].OnPressed.AddUFunction(this, n"HitP58");
        SetupMenu.Hits[58].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[59].OnPressed.AddUFunction(this, n"HitP59");
        SetupMenu.Hits[59].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[60].OnPressed.AddUFunction(this, n"HitP60");
        SetupMenu.Hits[60].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[61].OnPressed.AddUFunction(this, n"HitP61");
        SetupMenu.Hits[61].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[62].OnPressed.AddUFunction(this, n"HitP62");
        SetupMenu.Hits[62].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[63].OnPressed.AddUFunction(this, n"HitP63");
        SetupMenu.Hits[63].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[64].OnPressed.AddUFunction(this, n"HitP64");
        SetupMenu.Hits[64].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[65].OnPressed.AddUFunction(this, n"HitP65");
        SetupMenu.Hits[65].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[66].OnPressed.AddUFunction(this, n"HitP66");
        SetupMenu.Hits[66].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[67].OnPressed.AddUFunction(this, n"HitP67");
        SetupMenu.Hits[67].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[68].OnPressed.AddUFunction(this, n"HitP68");
        SetupMenu.Hits[68].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[69].OnPressed.AddUFunction(this, n"HitP69");
        SetupMenu.Hits[69].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[70].OnPressed.AddUFunction(this, n"HitP70");
        SetupMenu.Hits[70].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[71].OnPressed.AddUFunction(this, n"HitP71");
        SetupMenu.Hits[71].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[72].OnPressed.AddUFunction(this, n"HitP72");
        SetupMenu.Hits[72].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[73].OnPressed.AddUFunction(this, n"HitP73");
        SetupMenu.Hits[73].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[74].OnPressed.AddUFunction(this, n"HitP74");
        SetupMenu.Hits[74].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[75].OnPressed.AddUFunction(this, n"HitP75");
        SetupMenu.Hits[75].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[76].OnPressed.AddUFunction(this, n"HitP76");
        SetupMenu.Hits[76].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[77].OnPressed.AddUFunction(this, n"HitP77");
        SetupMenu.Hits[77].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[78].OnPressed.AddUFunction(this, n"HitP78");
        SetupMenu.Hits[78].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[79].OnPressed.AddUFunction(this, n"HitP79");
        SetupMenu.Hits[79].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[80].OnPressed.AddUFunction(this, n"HitP80");
        SetupMenu.Hits[80].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[81].OnPressed.AddUFunction(this, n"HitP81");
        SetupMenu.Hits[81].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[82].OnPressed.AddUFunction(this, n"HitP82");
        SetupMenu.Hits[82].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[83].OnPressed.AddUFunction(this, n"HitP83");
        SetupMenu.Hits[83].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[84].OnPressed.AddUFunction(this, n"HitP84");
        SetupMenu.Hits[84].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[85].OnPressed.AddUFunction(this, n"HitP85");
        SetupMenu.Hits[85].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[86].OnPressed.AddUFunction(this, n"HitP86");
        SetupMenu.Hits[86].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[87].OnPressed.AddUFunction(this, n"HitP87");
        SetupMenu.Hits[87].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[88].OnPressed.AddUFunction(this, n"HitP88");
        SetupMenu.Hits[88].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[89].OnPressed.AddUFunction(this, n"HitP89");
        SetupMenu.Hits[89].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[90].OnPressed.AddUFunction(this, n"HitP90");
        SetupMenu.Hits[90].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[91].OnPressed.AddUFunction(this, n"HitP91");
        SetupMenu.Hits[91].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[92].OnPressed.AddUFunction(this, n"HitP92");
        SetupMenu.Hits[92].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[93].OnPressed.AddUFunction(this, n"HitP93");
        SetupMenu.Hits[93].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[94].OnPressed.AddUFunction(this, n"HitP94");
        SetupMenu.Hits[94].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[95].OnPressed.AddUFunction(this, n"HitP95");
        SetupMenu.Hits[95].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[96].OnPressed.AddUFunction(this, n"HitP96");
        SetupMenu.Hits[96].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[97].OnPressed.AddUFunction(this, n"HitP97");
        SetupMenu.Hits[97].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[98].OnPressed.AddUFunction(this, n"HitP98");
        SetupMenu.Hits[98].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[99].OnPressed.AddUFunction(this, n"HitP99");
        SetupMenu.Hits[99].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[100].OnPressed.AddUFunction(this, n"HitP100");
        SetupMenu.Hits[100].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[101].OnPressed.AddUFunction(this, n"HitP101");
        SetupMenu.Hits[101].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[102].OnPressed.AddUFunction(this, n"HitP102");
        SetupMenu.Hits[102].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[103].OnPressed.AddUFunction(this, n"HitP103");
        SetupMenu.Hits[103].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[104].OnPressed.AddUFunction(this, n"HitP104");
        SetupMenu.Hits[104].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[105].OnPressed.AddUFunction(this, n"HitP105");
        SetupMenu.Hits[105].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[106].OnPressed.AddUFunction(this, n"HitP106");
        SetupMenu.Hits[106].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[107].OnPressed.AddUFunction(this, n"HitP107");
        SetupMenu.Hits[107].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[108].OnPressed.AddUFunction(this, n"HitP108");
        SetupMenu.Hits[108].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[109].OnPressed.AddUFunction(this, n"HitP109");
        SetupMenu.Hits[109].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[110].OnPressed.AddUFunction(this, n"HitP110");
        SetupMenu.Hits[110].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[111].OnPressed.AddUFunction(this, n"HitP111");
        SetupMenu.Hits[111].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[112].OnPressed.AddUFunction(this, n"HitP112");
        SetupMenu.Hits[112].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[113].OnPressed.AddUFunction(this, n"HitP113");
        SetupMenu.Hits[113].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[114].OnPressed.AddUFunction(this, n"HitP114");
        SetupMenu.Hits[114].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[115].OnPressed.AddUFunction(this, n"HitP115");
        SetupMenu.Hits[115].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[116].OnPressed.AddUFunction(this, n"HitP116");
        SetupMenu.Hits[116].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[117].OnPressed.AddUFunction(this, n"HitP117");
        SetupMenu.Hits[117].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[118].OnPressed.AddUFunction(this, n"HitP118");
        SetupMenu.Hits[118].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[119].OnPressed.AddUFunction(this, n"HitP119");
        SetupMenu.Hits[119].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[120].OnPressed.AddUFunction(this, n"HitP120");
        SetupMenu.Hits[120].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[121].OnPressed.AddUFunction(this, n"HitP121");
        SetupMenu.Hits[121].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[122].OnPressed.AddUFunction(this, n"HitP122");
        SetupMenu.Hits[122].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[123].OnPressed.AddUFunction(this, n"HitP123");
        SetupMenu.Hits[123].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[124].OnPressed.AddUFunction(this, n"HitP124");
        SetupMenu.Hits[124].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[125].OnPressed.AddUFunction(this, n"HitP125");
        SetupMenu.Hits[125].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[126].OnPressed.AddUFunction(this, n"HitP126");
        SetupMenu.Hits[126].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[127].OnPressed.AddUFunction(this, n"HitP127");
        SetupMenu.Hits[127].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[128].OnPressed.AddUFunction(this, n"HitP128");
        SetupMenu.Hits[128].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[129].OnPressed.AddUFunction(this, n"HitP129");
        SetupMenu.Hits[129].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[130].OnPressed.AddUFunction(this, n"HitP130");
        SetupMenu.Hits[130].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[131].OnPressed.AddUFunction(this, n"HitP131");
        SetupMenu.Hits[131].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[132].OnPressed.AddUFunction(this, n"HitP132");
        SetupMenu.Hits[132].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[133].OnPressed.AddUFunction(this, n"HitP133");
        SetupMenu.Hits[133].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[134].OnPressed.AddUFunction(this, n"HitP134");
        SetupMenu.Hits[134].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[135].OnPressed.AddUFunction(this, n"HitP135");
        SetupMenu.Hits[135].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[136].OnPressed.AddUFunction(this, n"HitP136");
        SetupMenu.Hits[136].OnReleased.AddUFunction(this, n"SlotRelease");
        SetupMenu.Hits[151].OnClicked.AddUFunction(this, n"Hit151");
        SetupMenu.Hits[152].OnClicked.AddUFunction(this, n"Hit152");
        SetupMenu.Hits[150].OnClicked.AddUFunction(this, n"Hit150");
        SetupMenu.Hits[145].OnClicked.AddUFunction(this, n"Hit145");
        SetupMenu.Hits[146].OnClicked.AddUFunction(this, n"Hit146");
        SetupMenu.Hits[147].OnClicked.AddUFunction(this, n"Hit147");
        SetupMenu.Hits[148].OnClicked.AddUFunction(this, n"Hit148");
        SetupMenu.Hits[149].OnClicked.AddUFunction(this, n"Hit149");
        SetupMenu.Hits[144].OnClicked.AddUFunction(this, n"Hit144");
        SetupMenu.Hits[141].OnClicked.AddUFunction(this, n"Hit141");
        SetupMenu.Hits[142].OnClicked.AddUFunction(this, n"Hit142");
        SetupMenu.Hits[143].OnClicked.AddUFunction(this, n"Hit143");
        SetupMenu.Hits[0].OnClicked.AddUFunction(this, n"Hit0");
        SetupMenu.Hits[1].OnClicked.AddUFunction(this, n"Hit1");
        SetupMenu.Hits[2].OnClicked.AddUFunction(this, n"Hit2");
        SetupMenu.Hits[3].OnClicked.AddUFunction(this, n"Hit3");
        SetupMenu.Hits[4].OnClicked.AddUFunction(this, n"Hit4");
        SetupMenu.Hits[5].OnClicked.AddUFunction(this, n"Hit5");
        SetupMenu.Hits[6].OnClicked.AddUFunction(this, n"Hit6");
        SetupMenu.Hits[7].OnClicked.AddUFunction(this, n"Hit7");
        SetupMenu.Hits[8].OnClicked.AddUFunction(this, n"Hit8");
        SetupMenu.Hits[9].OnClicked.AddUFunction(this, n"Hit9");
        SetupMenu.Hits[10].OnClicked.AddUFunction(this, n"Hit10");
        SetupMenu.Hits[11].OnClicked.AddUFunction(this, n"Hit11");
        SetupMenu.Hits[12].OnClicked.AddUFunction(this, n"Hit12");
        SetupMenu.Hits[13].OnClicked.AddUFunction(this, n"Hit13");
        SetupMenu.Hits[14].OnClicked.AddUFunction(this, n"Hit14");
        SetupMenu.Hits[15].OnClicked.AddUFunction(this, n"Hit15");
        SetupMenu.Hits[16].OnClicked.AddUFunction(this, n"Hit16");
        SetupMenu.Hits[17].OnClicked.AddUFunction(this, n"Hit17");
        SetupMenu.Hits[18].OnClicked.AddUFunction(this, n"Hit18");
        SetupMenu.Hits[19].OnClicked.AddUFunction(this, n"Hit19");
        SetupMenu.Hits[20].OnClicked.AddUFunction(this, n"Hit20");
        SetupMenu.Hits[21].OnClicked.AddUFunction(this, n"Hit21");
        SetupMenu.Hits[22].OnClicked.AddUFunction(this, n"Hit22");
        SetupMenu.Hits[23].OnClicked.AddUFunction(this, n"Hit23");
        SetupMenu.Hits[24].OnClicked.AddUFunction(this, n"Hit24");
        SetupMenu.Hits[25].OnClicked.AddUFunction(this, n"Hit25");
        SetupMenu.Hits[26].OnClicked.AddUFunction(this, n"Hit26");
        SetupMenu.Hits[27].OnClicked.AddUFunction(this, n"Hit27");
        SetupMenu.Hits[28].OnClicked.AddUFunction(this, n"Hit28");
        SetupMenu.Hits[29].OnClicked.AddUFunction(this, n"Hit29");
        SetupMenu.Hits[30].OnClicked.AddUFunction(this, n"Hit30");
        SetupMenu.Hits[31].OnClicked.AddUFunction(this, n"Hit31");
        SetupMenu.Hits[32].OnClicked.AddUFunction(this, n"Hit32");
        SetupMenu.Hits[33].OnClicked.AddUFunction(this, n"Hit33");
        SetupMenu.Hits[34].OnClicked.AddUFunction(this, n"Hit34");
        SetupMenu.Hits[35].OnClicked.AddUFunction(this, n"Hit35");
        SetupMenu.Hits[36].OnClicked.AddUFunction(this, n"Hit36");
        SetupMenu.Hits[37].OnClicked.AddUFunction(this, n"Hit37");
        SetupMenu.Hits[38].OnClicked.AddUFunction(this, n"Hit38");
        SetupMenu.Hits[39].OnClicked.AddUFunction(this, n"Hit39");
        SetupMenu.Hits[40].OnClicked.AddUFunction(this, n"Hit40");
        SetupMenu.Hits[41].OnClicked.AddUFunction(this, n"Hit41");
        SetupMenu.Hits[42].OnClicked.AddUFunction(this, n"Hit42");
        SetupMenu.Hits[43].OnClicked.AddUFunction(this, n"Hit43");
        SetupMenu.Hits[44].OnClicked.AddUFunction(this, n"Hit44");
        SetupMenu.Hits[45].OnClicked.AddUFunction(this, n"Hit45");
        SetupMenu.Hits[46].OnClicked.AddUFunction(this, n"Hit46");
        SetupMenu.Hits[47].OnClicked.AddUFunction(this, n"Hit47");
        SetupMenu.Hits[48].OnClicked.AddUFunction(this, n"Hit48");
        SetupMenu.Hits[49].OnClicked.AddUFunction(this, n"Hit49");
        SetupMenu.Hits[50].OnClicked.AddUFunction(this, n"Hit50");
        SetupMenu.Hits[51].OnClicked.AddUFunction(this, n"Hit51");
        SetupMenu.Hits[52].OnClicked.AddUFunction(this, n"Hit52");
        SetupMenu.Hits[53].OnClicked.AddUFunction(this, n"Hit53");
        SetupMenu.Hits[54].OnClicked.AddUFunction(this, n"Hit54");
        SetupMenu.Hits[55].OnClicked.AddUFunction(this, n"Hit55");
        SetupMenu.Hits[56].OnClicked.AddUFunction(this, n"Hit56");
        SetupMenu.Hits[57].OnClicked.AddUFunction(this, n"Hit57");
        SetupMenu.Hits[58].OnClicked.AddUFunction(this, n"Hit58");
        SetupMenu.Hits[59].OnClicked.AddUFunction(this, n"Hit59");
        SetupMenu.Hits[60].OnClicked.AddUFunction(this, n"Hit60");
        SetupMenu.Hits[61].OnClicked.AddUFunction(this, n"Hit61");
        SetupMenu.Hits[62].OnClicked.AddUFunction(this, n"Hit62");
        SetupMenu.Hits[63].OnClicked.AddUFunction(this, n"Hit63");
        SetupMenu.Hits[64].OnClicked.AddUFunction(this, n"Hit64");
        SetupMenu.Hits[65].OnClicked.AddUFunction(this, n"Hit65");
        SetupMenu.Hits[66].OnClicked.AddUFunction(this, n"Hit66");
        SetupMenu.Hits[67].OnClicked.AddUFunction(this, n"Hit67");
        SetupMenu.Hits[68].OnClicked.AddUFunction(this, n"Hit68");
        SetupMenu.Hits[69].OnClicked.AddUFunction(this, n"Hit69");
        SetupMenu.Hits[70].OnClicked.AddUFunction(this, n"Hit70");
        SetupMenu.Hits[71].OnClicked.AddUFunction(this, n"Hit71");
        SetupMenu.Hits[72].OnClicked.AddUFunction(this, n"Hit72");
        SetupMenu.Hits[73].OnClicked.AddUFunction(this, n"Hit73");
        SetupMenu.Hits[74].OnClicked.AddUFunction(this, n"Hit74");
        SetupMenu.Hits[75].OnClicked.AddUFunction(this, n"Hit75");
        SetupMenu.Hits[76].OnClicked.AddUFunction(this, n"Hit76");
        SetupMenu.Hits[77].OnClicked.AddUFunction(this, n"Hit77");
        SetupMenu.Hits[78].OnClicked.AddUFunction(this, n"Hit78");
        SetupMenu.Hits[79].OnClicked.AddUFunction(this, n"Hit79");
        SetupMenu.Hits[80].OnClicked.AddUFunction(this, n"Hit80");
        SetupMenu.Hits[81].OnClicked.AddUFunction(this, n"Hit81");
        SetupMenu.Hits[82].OnClicked.AddUFunction(this, n"Hit82");
        SetupMenu.Hits[83].OnClicked.AddUFunction(this, n"Hit83");
        SetupMenu.Hits[84].OnClicked.AddUFunction(this, n"Hit84");
        SetupMenu.Hits[85].OnClicked.AddUFunction(this, n"Hit85");
        SetupMenu.Hits[86].OnClicked.AddUFunction(this, n"Hit86");
        SetupMenu.Hits[87].OnClicked.AddUFunction(this, n"Hit87");
        SetupMenu.Hits[88].OnClicked.AddUFunction(this, n"Hit88");
        SetupMenu.Hits[89].OnClicked.AddUFunction(this, n"Hit89");
        SetupMenu.Hits[90].OnClicked.AddUFunction(this, n"Hit90");
        SetupMenu.Hits[91].OnClicked.AddUFunction(this, n"Hit91");
        SetupMenu.Hits[92].OnClicked.AddUFunction(this, n"Hit92");
        SetupMenu.Hits[93].OnClicked.AddUFunction(this, n"Hit93");
        SetupMenu.Hits[94].OnClicked.AddUFunction(this, n"Hit94");
        SetupMenu.Hits[95].OnClicked.AddUFunction(this, n"Hit95");
        SetupMenu.Hits[96].OnClicked.AddUFunction(this, n"Hit96");
        SetupMenu.Hits[97].OnClicked.AddUFunction(this, n"Hit97");
        SetupMenu.Hits[98].OnClicked.AddUFunction(this, n"Hit98");
        SetupMenu.Hits[99].OnClicked.AddUFunction(this, n"Hit99");
        SetupMenu.Hits[100].OnClicked.AddUFunction(this, n"Hit100");
        SetupMenu.Hits[101].OnClicked.AddUFunction(this, n"Hit101");
        SetupMenu.Hits[102].OnClicked.AddUFunction(this, n"Hit102");
        SetupMenu.Hits[103].OnClicked.AddUFunction(this, n"Hit103");
        SetupMenu.Hits[104].OnClicked.AddUFunction(this, n"Hit104");
        SetupMenu.Hits[105].OnClicked.AddUFunction(this, n"Hit105");
        SetupMenu.Hits[106].OnClicked.AddUFunction(this, n"Hit106");
        SetupMenu.Hits[107].OnClicked.AddUFunction(this, n"Hit107");
        SetupMenu.Hits[108].OnClicked.AddUFunction(this, n"Hit108");
        SetupMenu.Hits[109].OnClicked.AddUFunction(this, n"Hit109");
        SetupMenu.Hits[110].OnClicked.AddUFunction(this, n"Hit110");
        SetupMenu.Hits[111].OnClicked.AddUFunction(this, n"Hit111");
        SetupMenu.Hits[112].OnClicked.AddUFunction(this, n"Hit112");
        SetupMenu.Hits[113].OnClicked.AddUFunction(this, n"Hit113");
        SetupMenu.Hits[114].OnClicked.AddUFunction(this, n"Hit114");
        SetupMenu.Hits[115].OnClicked.AddUFunction(this, n"Hit115");
        SetupMenu.Hits[116].OnClicked.AddUFunction(this, n"Hit116");
        SetupMenu.Hits[117].OnClicked.AddUFunction(this, n"Hit117");
        SetupMenu.Hits[118].OnClicked.AddUFunction(this, n"Hit118");
        SetupMenu.Hits[119].OnClicked.AddUFunction(this, n"Hit119");
        SetupMenu.Hits[120].OnClicked.AddUFunction(this, n"Hit120");
        SetupMenu.Hits[121].OnClicked.AddUFunction(this, n"Hit121");
        SetupMenu.Hits[122].OnClicked.AddUFunction(this, n"Hit122");
        SetupMenu.Hits[123].OnClicked.AddUFunction(this, n"Hit123");
        SetupMenu.Hits[124].OnClicked.AddUFunction(this, n"Hit124");
        SetupMenu.Hits[125].OnClicked.AddUFunction(this, n"Hit125");
        SetupMenu.Hits[126].OnClicked.AddUFunction(this, n"Hit126");
        SetupMenu.Hits[127].OnClicked.AddUFunction(this, n"Hit127");
        SetupMenu.Hits[128].OnClicked.AddUFunction(this, n"Hit128");
        SetupMenu.Hits[129].OnClicked.AddUFunction(this, n"Hit129");
        SetupMenu.Hits[130].OnClicked.AddUFunction(this, n"Hit130");
        SetupMenu.Hits[131].OnClicked.AddUFunction(this, n"Hit131");
        SetupMenu.Hits[132].OnClicked.AddUFunction(this, n"Hit132");
        SetupMenu.Hits[133].OnClicked.AddUFunction(this, n"Hit133");
        SetupMenu.Hits[134].OnClicked.AddUFunction(this, n"Hit134");
        SetupMenu.Hits[135].OnClicked.AddUFunction(this, n"Hit135");
        SetupMenu.Hits[136].OnClicked.AddUFunction(this, n"Hit136");
    }

    UFUNCTION()
    void OnStartPressed()
    {
        if (Cfg == nullptr)
            Cfg = LoadCfg();
        Status("LOADING...");
        StartRun();
    }

    // ---- in-run splits panel (F8) ----

    bool bWePaused = false;

    void SetPanel(bool bOpen, bool bPause = true)
    {
        bPanelOpen = bOpen;
        if (bOpen && PanelMenu == nullptr)
        {
            PanelMenu = Cast<USpMenu>(WidgetBlueprint::CreateWidget(TSubclassOf<UUserWidget>(USpMenu::StaticClass()), Gameplay::GetPlayerController(0)));
            if (PanelMenu == nullptr)
            {
                bPanelOpen = false;
                return;
            }
            PanelMenu.ColX.Add(24);
            PanelMenu.ColX.Add(370);
            PanelMenu.ColX.Add(520);
            PanelMenu.ColX.Add(670);
            PanelMenu.Build(860, 740, 1.0, 0);
            PanelMenu.Owner = this;
            PanelMenu.AddToViewport(60);
            PanelMenu.SetCursor(-1);
        }
        // Treat the open panel like a pause, without the game's pause menu (which swallows F8):
        // plain world pause + visible cursor for dragging. Both are undone on close.
        APlayerController PCp = Gameplay::GetPlayerController(0);
        if (bOpen && bPause && !bWePaused && !Gameplay::IsGamePaused())
        {
            Gameplay::SetGamePaused(true);
            bWePaused = true;
            UNewVholumeGameInstance GIp = Cast<UNewVholumeGameInstance>(Gameplay::GetGameInstance());
            if (GIp != nullptr)
                GIp.PauseTimer();
        }
        else if (!bOpen && bWePaused)
        {
            Gameplay::SetGamePaused(false);
            bWePaused = false;
            UNewVholumeGameInstance GIr = Cast<UNewVholumeGameInstance>(Gameplay::GetGameInstance());
            if (GIr != nullptr)
                GIr.ResumeTimer();
        }
        if (PCp != nullptr)
            PCp.bShowMouseCursor = bOpen && (bWePaused || bFinalShown);
        if (!bOpen)
            PanelDrag.bOn = false;
        DragPlace(PanelDrag, PanelMenu, 860.0, 740.0, 16.0);
        if (PanelMenu != nullptr)
            PanelMenu.SetVisibility(bOpen ? ESlateVisibility::HitTestInvisible : ESlateVisibility::Collapsed);
        if (bOpen)
        {
            Stats = LoadStats();
            NextPanelDraw = 0;
            RefreshPanel();
        }
    }

    void RefreshPanel()
    {
        if (PanelMenu == nullptr || RunCache == nullptr)
            return;
        int N = RunCache.Order.Num();
        int Now = bFinalShown ? N : RunCache.Index;
        PanelMenu.ClearRows();
        bool bCh = RunCache.bChallenge;
        int TargetTotal = 0;
        int TargetDone = 0;
        if (bCh)
        {
            for (int t = 0; t < RunCache.TargetMs.Num(); t++)
            {
                TargetTotal += RunCache.TargetMs[t];
                if (t < RunCache.SplitIl.Num())
                    TargetDone += RunCache.TargetMs[t];
            }
        }
        if (bFinalShown && bCh)
        {
            int Tot = RunCache.SplitCum.Num() > 0 ? RunCache.SplitCum[RunCache.SplitCum.Num() - 1] : 0;
            bool bWin = Tot <= TargetTotal;
            int Diff = Tot - TargetTotal;
            FString TS = SpTimeMs(TargetTotal);
            FString DS = SpDelta(Diff);
            PanelMenu.SetLine(PanelMenu.Title, bWin ? "CHALLENGE BEATEN" : "CHALLENGE MISSED", bWin ? SpGold() : SpRed());
            PanelMenu.SetLine(PanelMenu.Subtitle, f"Target {TS}   You {DS} s", SpGrey());
        }
        else if (bFinalShown)
        {
            // Biggest time loss against the previous best IL.
            int WorstAt = -1;
            int WorstLoss = 0;
            for (int w = 0; w < RunCache.SplitIl.Num(); w++)
            {
                int Pv = RunCache.SplitPrevBest[w];
                if (Pv > 0 && RunCache.SplitIl[w] - Pv > WorstLoss)
                {
                    WorstLoss = RunCache.SplitIl[w] - Pv;
                    WorstAt = w;
                }
            }
            PanelMenu.SetLine(PanelMenu.Title, RunCache.PlayName != "" ? f"{RunCache.PlayName} COMPLETE" : "SHUFFLE% COMPLETE", SpGold());
            if (WorstAt >= 0)
            {
                FString WN = SpPretty(RunCache.Order[WorstAt]);
                FString WD = SpDelta(WorstLoss);
                PanelMenu.SetLine(PanelMenu.Subtitle, f"Most time lost: {WN} {WD}", SpGrey());
            }
            else
                PanelMenu.SetLine(PanelMenu.Subtitle, "Every split matched or beat your best.", SpGrey());
        }
        else
        {
            int Shown = Now + 1;
            if (bCh)
            {
                int Last = RunCache.SplitCum.Num() > 0 ? RunCache.SplitCum[RunCache.SplitCum.Num() - 1] : 0;
                FString TS = SpTimeMs(TargetTotal);
                FString PS = SpDelta(Last - TargetDone);
                PanelMenu.SetLine(PanelMenu.Title, "CHALLENGE", SpWhite());
                PanelMenu.SetLine(PanelMenu.Subtitle, f"Level {Shown} of {N}   Target {TS}   Pace {PS}", SpGrey());
            }
            else
            {
                PanelMenu.SetLine(PanelMenu.Title, RunCache.PlayName != "" ? RunCache.PlayName : "SHUFFLE%", SpWhite());
                PanelMenu.SetLine(PanelMenu.Subtitle, f"Level {Shown} of {N}", SpGrey());
            }
        }
        PanelMenu.Cell(0, 0, "LEVEL", SpGrey());
        PanelMenu.Cell(0, 1, "TIME", SpGrey());
        PanelMenu.Cell(0, 2, bCh ? "TARGET" : "BEST IL", SpGrey());
        PanelMenu.Cell(0, 3, "+/-", SpGrey());
        int Slots = SP_ROWS - 3;
        int Base = bFinalShown ? 0 : Math::Max(0, Math::Min(Now - 6, N - Slots));
        int Start = Math::Max(0, Math::Min(Base + PanelScroll, Math::Max(0, N - Slots)));
        PanelScroll = Start - Base;
        for (int r = 0; r < Slots; r++)
        {
            int S = Start + r;
            if (S >= N)
                break;
            int Row = r + 1;
            FString Mark = S == Now ? "> " : "  ";
            FString Num = f"{S + 1}";
            FLinearColor NameColor = S == Now ? SpGold() : (S < Now ? SpWhite() : SpGrey());
            FString Nm = SpPretty(RunCache.Order[S]);
            PanelMenu.Cell(Row, 0, f"{Mark}{Num}. {Nm}", NameColor);
            int Best = (bCh && S < RunCache.TargetMs.Num()) ? RunCache.TargetMs[S] : BestIlFor(RunCache.Order[S]);
            if (S < RunCache.SplitIl.Num())
            {
                int Il = RunCache.SplitIl[S];
                int Prev = RunCache.SplitPrevBest[S];
                PanelMenu.Cell(Row, 1, SpTimeMs(Il), SpWhite());
                if (Best > 0)
                    PanelMenu.Cell(Row, 2, SpTimeMs(Best), SpGrey());
                if (bCh)
                    PanelMenu.Cell(Row, 3, SpDelta(Il - Best), Il <= Best ? SpGold() : SpRed());
                else if (Prev <= 0)
                    PanelMenu.Cell(Row, 3, "NEW", SpGold());
                else if (Il < Prev)
                    PanelMenu.Cell(Row, 3, SpDelta(Il - Prev), SpGold());
                else
                    PanelMenu.Cell(Row, 3, SpDelta(Il - Prev), SpRed());
            }
            else
            {
                if (S == Now)
                    PanelMenu.Cell(Row, 1, SpTime(PanelLive + LevelBanked), SpGold());
                else
                    PanelMenu.Cell(Row, 1, "-", SpGrey());
                if (Best > 0)
                    PanelMenu.Cell(Row, 2, SpTimeMs(Best), SpGrey());
            }
        }
        // Totals: this run, the best finished run of this length, and the sum of the best ILs.
        int SumBest = 0;
        bool bAll = true;
        for (int i = 0; i < N; i++)
        {
            int B = BestIlFor(RunCache.Order[i]);
            if (B <= 0)
                bAll = false;
            else
                SumBest += B;
        }
        int BestRun = BestRunFor(N);
        FString RunStr = SpTime(RunTotal);
        if (bFinalShown && RunCache.SplitCum.Num() > 0)
            RunStr = SpTimeMs(RunCache.SplitCum[RunCache.SplitCum.Num() - 1]);
        PanelMenu.Cell(SP_ROWS - 1, 0, f"RUN  {RunStr}", SpGold());
        if (bCh)
        {
            FString TT = SpTimeMs(TargetTotal);
            PanelMenu.Cell(SP_ROWS - 2, 0, f"Target total {TT}", SpGrey());
        }
        else if (BestRun > 0)
        {
            FString BR = SpTimeMs(BestRun);
            PanelMenu.Cell(SP_ROWS - 2, 2, f"Best run {BR}", SpGrey());
        }
        if (bAll && !bCh)
        {
            FString SB = SpTimeMs(SumBest);
            PanelMenu.Cell(SP_ROWS - 2, 0, f"Sum of best {SB}", SpGrey());
        }
        PanelMenu.SetLine(PanelMenu.Footer, "F8 or [ X ]: close   Wheel / PgUp / PgDn: scroll   Drag: move", SpGrey());
        PanelMenu.SetLine(PanelMenu.Footer2, "Read-only: your IL and speedrun times are untouched.", SpGrey());
    }

    // ---- playlist ----

    TArray<FString> BuildPlaylist()
    {
        TArray<FString> Pool;
        TArray<FString> All = TabList();
        for (int i = 0; i < All.Num(); i++)
        {
            if (!IsExcluded(All[i]))
                Pool.Add(All[i]);
        }
        // Unticked "Racetrack first" / "End with Credits" only unpin them: they stay in the shuffle.
        if (EndsApply() && !Cfg.bRacetrackFirst && !IsExcluded(SpRacetrack()))
            Pool.Add(SpRacetrack());
        if (EndsApply() && !Cfg.bCreditsLast && !IsExcluded(SpCredits()))
            Pool.Add(SpCredits());
        for (int i = Pool.Num() - 1; i > 0; i--)
        {
            int j = Math::RandRange(0, i);
            FString Tmp = Pool[i];
            Pool[i] = Pool[j];
            Pool[j] = Tmp;
        }
        int Want = Pool.Num();
        if (Cfg.Length > 0)
            Want = Math::Min(Pool.Num(), Math::Max(0, Cfg.Length - FixedCount()));
        TArray<FString> Out;
        if (EndsApply() && Cfg.bRacetrackFirst)
            Out.Add(SpRacetrack());
        for (int i = 0; i < Want; i++)
            Out.Add(Pool[i]);
        if (EndsApply() && Cfg.bCreditsLast)
            Out.Add(SpCredits());
        return Out;
    }

    // ---- run history: a list of recent runs (mode, time, versus your best) and a splits view per run ----

    UShufflePercentRuns Runs;
    USpMenu HistMenu;
    bool bHistOpen = false;
    int HistView = 0;       // 0 list, 1 splits of one run
    int HistSel = 0;        // 0 = newest
    int HistScroll = 0;

    void LoadRuns()
    {
        Runs = Cast<UShufflePercentRuns>(Gameplay::LoadGameFromSlot("ShufflePercentRuns", 0));
        if (Runs == nullptr)
            Runs = Cast<UShufflePercentRuns>(Gameplay::CreateSaveGameObject(TSubclassOf<USaveGame>(UShufflePercentRuns::StaticClass())));
    }

    int RunStart(int Idx)
    {
        int S = 0;
        for (int i = 0; i < Idx; i++)
            S += Runs.Counts[i];
        return S;
    }

    void SaveRunRecord(UShufflePercentSave Run, bool bDone)
    {
        LoadRuns();
        if (Runs == nullptr || Run == nullptr)
            return;
        int At = -1;
        for (int i = 0; i < Runs.Ids.Num(); i++)
        {
            if (Runs.Ids[i] == Run.RunId)
                At = i;
        }
        int N = Run.Order.Num();
        int S = 0;
        if (At >= 0)
        {
            S = RunStart(At);
            int Old = Runs.Counts[At];
            for (int k = 0; k < Old; k++)
            {
                Runs.Maps.RemoveAt(S);
                Runs.Il.RemoveAt(S);
                Runs.Prev.RemoveAt(S);
                Runs.Cum.RemoveAt(S);
                Runs.Target.RemoveAt(S);
            }
        }
        else
        {
            S = Runs.Maps.Num();
            FString T = Run.PlayName != "" ? Run.PlayName : (Run.bChallenge ? "CHALLENGE" : "SHUFFLE%");
            Runs.Ids.Add(Run.RunId);
            Runs.Titles.Add(T);
            Runs.Counts.Add(N);
            Runs.Done.Add(bDone);
            Runs.Kinds.Add(Run.bOrdered ? 2 : (Run.bChallenge ? 1 : 0));
            At = Runs.Ids.Num() - 1;
        }
        for (int k = 0; k < N; k++)
        {
            Runs.Maps.Insert(Run.Order[k], S + k);
            Runs.Il.Insert(k < Run.SplitIl.Num() ? Run.SplitIl[k] : 0, S + k);
            Runs.Prev.Insert(k < Run.SplitPrevBest.Num() ? Run.SplitPrevBest[k] : 0, S + k);
            Runs.Cum.Insert(k < Run.SplitCum.Num() ? Run.SplitCum[k] : 0, S + k);
            Runs.Target.Insert((Run.bChallenge && k < Run.TargetMs.Num()) ? Run.TargetMs[k] : 0, S + k);
        }
        Runs.Counts[At] = N;
        Runs.Done[At] = bDone;
        // Keep the newest 60 runs.
        while (Runs.Ids.Num() > 60)
        {
            int C0 = Runs.Counts[0];
            for (int k = 0; k < C0; k++)
            {
                Runs.Maps.RemoveAt(0);
                Runs.Il.RemoveAt(0);
                Runs.Prev.RemoveAt(0);
                Runs.Cum.RemoveAt(0);
                Runs.Target.RemoveAt(0);
            }
            Runs.Ids.RemoveAt(0);
            Runs.Titles.RemoveAt(0);
            Runs.Counts.RemoveAt(0);
            Runs.Done.RemoveAt(0);
            Runs.Kinds.RemoveAt(0);
        }
        Gameplay::SaveGameToSlot(Runs, "ShufflePercentRuns", 0);
    }

    // Total run time (ms) of a record: the last finished split's running total.
    int RunTotalOf(int I)
    {
        int S = RunStart(I);
        int T = 0;
        for (int k = 0; k < Runs.Counts[I]; k++)
        {
            if (Runs.Cum[S + k] > 0)
                T = Runs.Cum[S + k];
        }
        return T;
    }

    int RunTargetOf(int I)
    {
        int S = RunStart(I);
        int T = 0;
        for (int k = 0; k < Runs.Counts[I]; k++)
            T += Runs.Target[S + k];
        return T;
    }

    int RunSplitsDone(int I)
    {
        int S = RunStart(I);
        int N = 0;
        for (int k = 0; k < Runs.Counts[I]; k++)
        {
            if (Runs.Cum[S + k] > 0)
                N++;
        }
        return N;
    }

    // Best finished total of the same mode and length, ignoring run I (0 = none).
    int BestOtherTotal(int I)
    {
        int Best = 0;
        for (int j = 0; j < Runs.Ids.Num(); j++)
        {
            if (j == I || !Runs.Done[j] || Runs.Titles[j] != Runs.Titles[I] || Runs.Counts[j] != Runs.Counts[I])
                continue;
            int T = RunTotalOf(j);
            if (T > 0 && (Best == 0 || T < Best))
                Best = T;
        }
        return Best;
    }

    // How a run compares: text and colour for the "vs best" column.
    FString RunVsText(int I, FLinearColor& OutColor)
    {
        int N = Runs.Counts[I];
        if (!Runs.Done[I])
        {
            int Got = RunSplitsDone(I);
            OutColor = SpGrey();
            return f"DNF {Got}/{N}";
        }
        int Total = RunTotalOf(I);
        if (Runs.Kinds[I] == 1)
        {
            int Diff = Total - RunTargetOf(I);
            FString DiffS = SpDelta(Diff);
            if (Diff <= 0)
            {
                OutColor = SpGold();
                return f"BEAT {DiffS}";
            }
            OutColor = SpRed();
            return f"MISS {DiffS}";
        }
        int Other = BestOtherTotal(I);
        if (Other <= 0)
        {
            OutColor = SpGold();
            return "FIRST";
        }
        if (Total < Other)
        {
            FString PbS = SpDelta(Total - Other);
            OutColor = SpGold();
            return f"PB {PbS}";
        }
        OutColor = SpRed();
        return SpDelta(Total - Other);
    }

    // "2026.11.30-19.58.01" -> "2026.11.30 19.58"
    FString RunDate(int I)
    {
        return Runs.Ids[I].Replace("-", " ");
    }

    void OpenHistory()
    {
        Runs = nullptr;
        LoadRuns();
        if (HistMenu == nullptr)
        {
            HistMenu = Cast<USpMenu>(WidgetBlueprint::CreateWidget(TSubclassOf<UUserWidget>(USpMenu::StaticClass()), Gameplay::GetPlayerController(0)));
            if (HistMenu == nullptr)
            {
                OpenSetup();
                return;
            }
            HistMenu.ColX.Add(24);
            HistMenu.ColX.Add(360);
            HistMenu.ColX.Add(600);
            HistMenu.ColX.Add(770);
            HistMenu.Build(960, 740, 1.0, 0);
            HistMenu.AddToViewport(60);
            HistMenu.SetCursor(-1);
        }
        HistView = 0;
        HistSel = 0;
        HistScroll = 0;
        bHistOpen = true;
        HistMenu.SetVisibility(ESlateVisibility::SelfHitTestInvisible);
        MenuTickStart();
        DragPlace(HistDrag, HistMenu, 960.0, 740.0, 30.0);
        RefreshHistory();
    }

    void CloseHistory()
    {
        bHistOpen = false;
        HistDrag.bOn = false;
        if (HistMenu != nullptr)
            HistMenu.SetVisibility(ESlateVisibility::Collapsed);
        OpenSetup();
    }

    void RefreshHistory()
    {
        if (HistMenu == nullptr || Runs == nullptr)
            return;
        HistMenu.ClearRows();
        int R = Runs.Ids.Num();
        if (R == 0)
        {
            HistMenu.SetLine(HistMenu.Title, "RUN HISTORY", SpWhite());
            HistMenu.SetLine(HistMenu.Subtitle, "No runs yet. Start one from the setup screen.", SpGrey());
            HistMenu.SetLine(HistMenu.Footer, "Click [ X ] or press Esc to go back.", SpGrey());
            HistMenu.SetLine(HistMenu.Footer2, "", SpGrey());
            return;
        }
        if (HistView == 1)
            RefreshHistoryDetail();
        else
            RefreshHistoryList();
    }

    void RefreshHistoryList()
    {
        int R = Runs.Ids.Num();
        int Fin = 0;
        for (int i = 0; i < R; i++)
        {
            if (Runs.Done[i])
                Fin++;
        }
        HistMenu.SetLine(HistMenu.Title, "RUN HISTORY", SpWhite());
        HistMenu.SetLine(HistMenu.Subtitle, f"{R} runs   {Fin} finished   click a run for its splits", SpGrey());
        HistMenu.Cell(0, 0, "DATE (UTC)", SpGrey());
        HistMenu.Cell(0, 1, "MODE", SpGrey());
        HistMenu.Cell(0, 2, "TIME", SpGrey());
        HistMenu.Cell(0, 3, "VS BEST", SpGrey());
        int Rows = 13;
        HistScroll = Math::Max(0, Math::Min(HistScroll, Math::Max(0, R - Rows)));
        for (int r = 0; r < Rows; r++)
        {
            int Sel = HistScroll + r;
            if (Sel >= R)
                break;
            int I = R - 1 - Sel;
            int Row = r + 1;
            int N = Runs.Counts[I];
            FString TitleI = Runs.Titles[I];
            FString Mode = f"{TitleI} {N}";
            int Total = RunTotalOf(I);
            HistMenu.Cell(Row, 0, RunDate(I), SpWhite());
            HistMenu.Cell(Row, 1, Mode, SpWhite());
            HistMenu.Cell(Row, 2, Total > 0 ? SpTimeMs(Total) : "-", SpWhite());
            FLinearColor Col = SpGrey();
            FString Vs = RunVsText(I, Col);
            HistMenu.Cell(Row, 3, Vs, Col);
        }
        // Personal bests: the best finished time for each recent mode and length.
        HistMenu.Cell(15, 0, "PERSONAL BESTS", SpGrey());
        TArray<FString> SeenT;
        TArray<int> SeenN;
        int Line = 16;
        for (int k = R - 1; k >= 0 && Line <= 18; k--)
        {
            bool bSeen = false;
            for (int q = 0; q < SeenT.Num(); q++)
            {
                if (SeenT[q] == Runs.Titles[k] && SeenN[q] == Runs.Counts[k])
                    bSeen = true;
            }
            if (bSeen)
                continue;
            SeenT.Add(Runs.Titles[k]);
            SeenN.Add(Runs.Counts[k]);
            int Best = 0;
            int Count = 0;
            for (int j = 0; j < R; j++)
            {
                if (Runs.Done[j] && Runs.Titles[j] == Runs.Titles[k] && Runs.Counts[j] == Runs.Counts[k])
                {
                    Count++;
                    int T = RunTotalOf(j);
                    if (Best == 0 || (T > 0 && T < Best))
                        Best = T;
                }
            }
            if (Count == 0)
                continue;
            int Nn = Runs.Counts[k];
            FString TitleK = Runs.Titles[k];
            HistMenu.Cell(Line, 0, f"{TitleK} {Nn}", SpWhite());
            HistMenu.Cell(Line, 1, SpTimeMs(Best), SpGold());
            HistMenu.Cell(Line, 2, f"{Count} finished", SpGrey());
            Line++;
        }
        HistMenu.SetLine(HistMenu.Footer, "Mouse wheel / PgUp / PgDn: scroll    Click a run: splits", SpGrey());
        HistMenu.SetLine(HistMenu.Footer2, "[ X ] or Esc: back to setup    Drag the window anywhere", SpGrey());
    }

    void RefreshHistoryDetail()
    {
        int R = Runs.Ids.Num();
        HistSel = Math::Max(0, Math::Min(HistSel, R - 1));
        int I = R - 1 - HistSel;
        int N = Runs.Counts[I];
        int S = RunStart(I);
        bool bCh = Runs.Kinds[I] == 1;
        int Total = RunTotalOf(I);
        FString TotS = SpTimeMs(Total);
        FLinearColor Col = SpGrey();
        FString Vs = RunVsText(I, Col);
        FString Title = Runs.Titles[I];
        FString Date = RunDate(I);
        HistMenu.SetLine(HistMenu.Title, f"{Title}", SpWhite());
        HistMenu.SetLine(HistMenu.Subtitle, f"{Date}   {TotS}   {Vs}", SpGrey());
        HistMenu.Cell(0, 0, "LEVEL", SpGrey());
        HistMenu.Cell(0, 1, "TIME", SpGrey());
        HistMenu.Cell(0, 2, bCh ? "TARGET" : "BEST IL", SpGrey());
        HistMenu.Cell(0, 3, "+/-", SpGrey());
        int Slots = SP_ROWS - 3;
        HistScroll = Math::Max(0, Math::Min(HistScroll, Math::Max(0, N - Slots)));
        for (int r = 0; r < Slots; r++)
        {
            int K = HistScroll + r;
            if (K >= N)
                break;
            int Row = r + 1;
            FString Num = f"{K + 1}";
            FString Nm = SpPretty(Runs.Maps[S + K]);
            bool bHas = Runs.Cum[S + K] > 0;
            HistMenu.Cell(Row, 0, f"{Num}. {Nm}", bHas ? SpWhite() : SpGrey());
            if (!bHas)
            {
                HistMenu.Cell(Row, 1, "-", SpGrey());
                continue;
            }
            int Il = Runs.Il[S + K];
            int Prev = Runs.Prev[S + K];
            HistMenu.Cell(Row, 1, SpTimeMs(Il), SpWhite());
            if (bCh)
            {
                int Tg = Runs.Target[S + K];
                HistMenu.Cell(Row, 2, SpTimeMs(Tg), SpGrey());
                HistMenu.Cell(Row, 3, SpDelta(Il - Tg), Il <= Tg ? SpGold() : SpRed());
            }
            else if (Prev > 0)
            {
                HistMenu.Cell(Row, 2, SpTimeMs(Prev), SpGrey());
                HistMenu.Cell(Row, 3, SpDelta(Il - Prev), Il < Prev ? SpGold() : SpRed());
            }
            else
                HistMenu.Cell(Row, 3, "NEW", SpGold());
        }
        HistMenu.Cell(SP_ROWS - 2, 0, "< BACK TO LIST", SpGold());
        HistMenu.Cell(SP_ROWS - 2, 1, "< NEWER", SpGold());
        HistMenu.Cell(SP_ROWS - 2, 2, "OLDER >", SpGold());
        HistMenu.Cell(SP_ROWS - 1, 0, f"RUN  {TotS}", SpGold());
        HistMenu.SetLine(HistMenu.Footer, "Mouse wheel / PgUp / PgDn: scroll    Left / Right: change run", SpGrey());
        HistMenu.SetLine(HistMenu.Footer2, "Esc: back to list    [ X ]: back to setup", SpGrey());
    }

    void HistUpdate(APlayerController PC, bool kClick, bool kBack, bool kEsc)
    {
        bool bDown = PC.IsInputKeyDown(EKeys::LeftMouseButton);
        FVector2D L = DragLocal(HistDrag, 960.0, 740.0, bDown);
        bool bChanged = false;
        int R = Runs != nullptr ? Runs.Ids.Num() : 0;
        int Wheel = WheelDir(PC) * 3;
        if (PollKey(PC, EKeys::PageUp, 132, true))
            Wheel -= 10;
        if (PollKey(PC, EKeys::PageDown, 133, true))
            Wheel += 10;
        if (Wheel != 0)
        {
            HistScroll += Wheel;
            bChanged = true;
        }
        if (HistView == 1)
        {
            if (PollKey(PC, EKeys::Left, 130, true))
            {
                HistSel--;
                HistScroll = 0;
                bChanged = true;
            }
            if (PollKey(PC, EKeys::Right, 131, true))
            {
                HistSel++;
                HistScroll = 0;
                bChanged = true;
            }
        }
        if (kEsc || kBack)
        {
            if (HistView == 1)
            {
                HistView = 0;
                HistScroll = 0;
                bChanged = true;
            }
            else
            {
                CloseHistory();
                return;
            }
        }
        else if (kClick && InWindow(L, 960.0, 740.0))
        {
            if (InCloseBox(L, 960.0))
            {
                CloseHistory();
                return;
            }
            int Row = Math::FloorToInt((L.Y - SP_ROW_Y) / SP_ROW_H);
            if (HistView == 0 && Row >= 1 && Row <= 13 && HistScroll + Row - 1 < R)
            {
                HistSel = HistScroll + Row - 1;
                HistView = 1;
                HistScroll = 0;
                bChanged = true;
            }
            else if (HistView == 1 && Row == SP_ROWS - 2)
            {
                if (L.X >= 14 && L.X <= 340)
                {
                    HistView = 0;
                    HistScroll = 0;
                }
                else if (L.X >= 350 && L.X <= 590)
                    HistSel--;
                else if (L.X >= 590 && L.X <= 760)
                    HistSel++;
                bChanged = true;
            }
            else
                DragBegin(HistDrag, 960.0, 740.0, L);
        }
        DragPlace(HistDrag, HistMenu, 960.0, 740.0, 30.0);
        if (bChanged)
            RefreshHistory();
    }

    // ---- custom playlists ----

    void LoadPlaylists()
    {
        if (Pls != nullptr)
            return;
        Pls = Cast<UShufflePercentPlaylists>(Gameplay::LoadGameFromSlot("ShufflePercentPlaylists", 0));
        if (Pls == nullptr)
            Pls = Cast<UShufflePercentPlaylists>(Gameplay::CreateSaveGameObject(TSubclassOf<USaveGame>(UShufflePercentPlaylists::StaticClass())));
    }

    void SavePlaylists()
    {
        if (Pls != nullptr)
            Gameplay::SaveGameToSlot(Pls, "ShufflePercentPlaylists", 0);
    }

    int PlStart(int Idx)
    {
        int S = 0;
        for (int i = 0; i < Idx; i++)
            S += Pls.Counts[i];
        return S;
    }

    int PlIndexOf(FString Path)
    {
        for (int i = 0; i < PlPaths.Num(); i++)
        {
            if (PlPaths[i] == Path)
                return i;
        }
        return -1;
    }

    void PlSelect(int Idx)
    {
        PlPaths.Empty();
        if (Pls == nullptr || Idx < 0 || Idx >= Pls.Names.Num())
        {
            Cfg.PlIndex = -1;
            return;
        }
        Cfg.PlIndex = Idx;
        int S = PlStart(Idx);
        for (int k = 0; k < Pls.Counts[Idx]; k++)
            PlPaths.Add(Pls.Items[S + k]);
        Cfg.bRacetrackFirst = Pls.Race[Idx];
        Cfg.bCreditsLast = Pls.Cred[Idx];
        PlShowWholePlaylist();
        SaveCfg();
    }

    bool InPoolShown(FString Path)
    {
        TArray<int> Cats = ModeCats();
        for (int c = 0; c < Cats.Num(); c++)
        {
            TArray<FString> L = CatShown(Cats[c]);
            for (int i = 0; i < L.Num(); i++)
            {
                if (L[i] == Path)
                    return true;
            }
        }
        return false;
    }

    // Remove playlist picks that are not in the pool currently shown, and save the playlist.
    void PlDropOutsidePool()
    {
        bool bChanged = false;
        for (int i = PlPaths.Num() - 1; i >= 0; i--)
        {
            if (!InPoolShown(PlPaths[i]))
            {
                PlPaths.RemoveAt(i);
                bChanged = true;
            }
        }
        if (bChanged)
            PlCommit();
    }

    // Loading a playlist shows a pool that holds all of its levels (MAIN, B-SIDES, OTHER, or ALL if mixed).
    void PlShowWholePlaylist()
    {
        bool bMain = false;
        bool bB = false;
        bool bOther = false;
        for (int k = 0; k < PlPaths.Num(); k++)
        {
            FString P = PlPaths[k];
            bool bFound = false;
            for (int c = 0; c < 3 && !bFound; c++)
            {
                TArray<FString> L = CatShown(c);
                for (int i = 0; i < L.Num(); i++)
                {
                    if (L[i] == P)
                    {
                        if (c == 0)
                            bMain = true;
                        else if (c == 1)
                            bB = true;
                        else
                            bOther = true;
                        bFound = true;
                        break;
                    }
                }
            }
        }
        int Kinds = (bMain ? 1 : 0) + (bB ? 1 : 0) + (bOther ? 1 : 0);
        if (Kinds == 0)
            return;
        if (Kinds > 1)
            Mode = 2;
        else if (bMain)
            Mode = 0;
        else if (bB)
            Mode = 1;
        else
            Mode = 3;
    }

    // Write the working list (and the two ticks) back into the selected playlist.
    void PlCommit()
    {
        if (Pls == nullptr || Cfg.PlIndex < 0 || Cfg.PlIndex >= Pls.Names.Num())
            return;
        int Idx = Cfg.PlIndex;
        int S = PlStart(Idx);
        int Old = Pls.Counts[Idx];
        for (int k = 0; k < Old; k++)
            Pls.Items.RemoveAt(S);
        for (int k = 0; k < PlPaths.Num(); k++)
            Pls.Items.Insert(PlPaths[k], S + k);
        Pls.Counts[Idx] = PlPaths.Num();
        Pls.Race[Idx] = Cfg.bRacetrackFirst;
        Pls.Cred[Idx] = Cfg.bCreditsLast;
        SavePlaylists();
    }

    void PlNew(FString Name)
    {
        if (Pls == nullptr)
            return;
        Pls.Names.Add(Name);
        Pls.Counts.Add(0);
        Pls.Race.Add(true);
        Pls.Cred.Add(true);
        SavePlaylists();
        PlSelect(Pls.Names.Num() - 1);
    }

    void PlEnter()
    {
        LoadPlaylists();
        if (Pls == nullptr)
            return;
        if (Pls.Names.Num() == 0)
            PlNew("PLAYLIST 1");
        else if (Cfg.PlIndex >= 0 && Cfg.PlIndex < Pls.Names.Num())
            PlSelect(Cfg.PlIndex);
        else
            PlSelect(0);
    }

    void PlSetList(TArray<FString> L, bool bAdd)
    {
        for (int i = 0; i < L.Num(); i++)
        {
            int At = PlIndexOf(L[i]);
            if (bAdd && At < 0)
                PlPaths.Add(L[i]);
            else if (!bAdd && At >= 0)
                PlPaths.RemoveAt(At);
        }
        PlCommit();
    }

    void PlAction(int Id)
    {
        if (Pls == nullptr)
            return;
        if (Id == 145)
        {
            bNaming = false;
            if (Pls.Names.Num() > 0)
                PlSelect((Cfg.PlIndex + 1) % Pls.Names.Num());
        }
        else if (Id == 146)
        {
            if (Cfg.PlIndex >= 0 && Cfg.PlIndex < Pls.Names.Num())
            {
                bNaming = true;
                NameBackup = Pls.Names[Cfg.PlIndex];
                NameBuf.Empty();
                Pls.Names[Cfg.PlIndex] = "";
            }
        }
        else if (Id == 147)
        {
            bNaming = false;
            int Next = Pls.Names.Num() + 1;
            PlNew(f"PLAYLIST {Next}");
        }
        else if (Id == 148)
        {
            bNaming = false;
            int Idx = Cfg.PlIndex;
            if (Idx >= 0 && Idx < Pls.Names.Num())
            {
                int S = PlStart(Idx);
                int C = Pls.Counts[Idx];
                for (int k = 0; k < C; k++)
                    Pls.Items.RemoveAt(S);
                Pls.Names.RemoveAt(Idx);
                Pls.Counts.RemoveAt(Idx);
                Pls.Race.RemoveAt(Idx);
                Pls.Cred.RemoveAt(Idx);
                SavePlaylists();
                if (Pls.Names.Num() == 0)
                    PlNew("PLAYLIST 1");
                else
                    PlSelect(Math::Min(Idx, Pls.Names.Num() - 1));
            }
        }
        else if (Id == 149)
        {
            // Preset: every main level then every B-side, racetrack first, credits last (All Author Times).
            bNaming = false;
            int At = -1;
            for (int i = 0; i < Pls.Names.Num(); i++)
            {
                if (Pls.Names[i] == "A.A.T")
                    At = i;
            }
            if (At < 0)
            {
                PlNew("A.A.T");
                At = Cfg.PlIndex;
            }
            else
                PlSelect(At);
            PlPaths.Empty();
            TArray<FString> Mains = SpMainMaps();
            for (int i = 0; i < Mains.Num(); i++)
            {
                if (Mains[i] != SpRacetrack() && Mains[i] != SpCredits())
                    PlPaths.Add(Mains[i]);
            }
            TArray<FString> Bs = SpBSideMaps();
            for (int i = 0; i < Bs.Num(); i++)
                PlPaths.Add(Bs[i]);
            Cfg.bRacetrackFirst = true;
            Cfg.bCreditsLast = true;
            PlCommit();
        }
        SaveCfg();
    }

    void RefreshPlaylistUi()
    {
        bool bOn = Cfg.bPlaylist;
        FString Nm = "";
        if (bOn && Pls != nullptr && Cfg.PlIndex >= 0 && Cfg.PlIndex < Pls.Names.Num())
        {
            Nm = Pls.Names[Cfg.PlIndex];
            if (bNaming)
                Nm = f"{Nm}_";
        }
        SetupMenu.SetLine(PlNameText, bOn ? f"< {Nm} >" : "", bNaming ? SpGold() : SpWhite());
        SetupMenu.SetLine(PlRename, bOn ? (bNaming ? "TYPE, ENTER" : "RENAME") : "", SpGold());
        SetupMenu.SetLine(PlNewT, bOn ? "NEW" : "", SpGold());
        SetupMenu.SetLine(PlDelT, bOn ? "DELETE" : "", SpGold());
        SetupMenu.SetLine(PlAatT, bOn ? "A.A.T PRESET" : "", SpGold());
    }

    void BuildNameKeys()
    {
        if (NameKeys.Num() > 0)
            return;
        NameKeys.Add(EKeys::A);
        NameChars.Add("A");
        NameKeys.Add(EKeys::B);
        NameChars.Add("B");
        NameKeys.Add(EKeys::C);
        NameChars.Add("C");
        NameKeys.Add(EKeys::D);
        NameChars.Add("D");
        NameKeys.Add(EKeys::E);
        NameChars.Add("E");
        NameKeys.Add(EKeys::F);
        NameChars.Add("F");
        NameKeys.Add(EKeys::G);
        NameChars.Add("G");
        NameKeys.Add(EKeys::H);
        NameChars.Add("H");
        NameKeys.Add(EKeys::I);
        NameChars.Add("I");
        NameKeys.Add(EKeys::J);
        NameChars.Add("J");
        NameKeys.Add(EKeys::K);
        NameChars.Add("K");
        NameKeys.Add(EKeys::L);
        NameChars.Add("L");
        NameKeys.Add(EKeys::M);
        NameChars.Add("M");
        NameKeys.Add(EKeys::N);
        NameChars.Add("N");
        NameKeys.Add(EKeys::O);
        NameChars.Add("O");
        NameKeys.Add(EKeys::P);
        NameChars.Add("P");
        NameKeys.Add(EKeys::Q);
        NameChars.Add("Q");
        NameKeys.Add(EKeys::R);
        NameChars.Add("R");
        NameKeys.Add(EKeys::S);
        NameChars.Add("S");
        NameKeys.Add(EKeys::T);
        NameChars.Add("T");
        NameKeys.Add(EKeys::U);
        NameChars.Add("U");
        NameKeys.Add(EKeys::V);
        NameChars.Add("V");
        NameKeys.Add(EKeys::W);
        NameChars.Add("W");
        NameKeys.Add(EKeys::X);
        NameChars.Add("X");
        NameKeys.Add(EKeys::Y);
        NameChars.Add("Y");
        NameKeys.Add(EKeys::Z);
        NameChars.Add("Z");
        NameKeys.Add(EKeys::Zero);
        NameChars.Add("0");
        NameKeys.Add(EKeys::One);
        NameChars.Add("1");
        NameKeys.Add(EKeys::Two);
        NameChars.Add("2");
        NameKeys.Add(EKeys::Three);
        NameChars.Add("3");
        NameKeys.Add(EKeys::Four);
        NameChars.Add("4");
        NameKeys.Add(EKeys::Five);
        NameChars.Add("5");
        NameKeys.Add(EKeys::Six);
        NameChars.Add("6");
        NameKeys.Add(EKeys::Seven);
        NameChars.Add("7");
        NameKeys.Add(EKeys::Eight);
        NameChars.Add("8");
        NameKeys.Add(EKeys::Nine);
        NameChars.Add("9");
        NameKeys.Add(EKeys::SpaceBar);
        NameChars.Add(" ");
        NameKeys.Add(EKeys::Hyphen);
        NameChars.Add("-");
    }

    void HandleNaming(APlayerController PC, bool kBack, bool kEsc)
    {
        BuildNameKeys();
        int Idx = Cfg.PlIndex;
        if (Pls == nullptr || Idx < 0 || Idx >= Pls.Names.Num())
        {
            bNaming = false;
            return;
        }
        bool bEnter = PollKey(PC, EKeys::Enter, 90, false);
        if (kEsc)
        {
            Pls.Names[Idx] = NameBackup;
            bNaming = false;
        }
        else if (bEnter)
        {
            if (Pls.Names[Idx] == "")
                Pls.Names[Idx] = NameBackup;
            bNaming = false;
            SavePlaylists();
        }
        else
        {
            if (kBack && NameBuf.Num() > 0)
                NameBuf.RemoveAt(NameBuf.Num() - 1);
            for (int i = 0; i < NameKeys.Num(); i++)
            {
                if (PollKey(PC, NameKeys[i], 100 + i, false) && NameBuf.Num() < 12)
                    NameBuf.Add(NameChars[i]);
            }
            FString Joined = "";
            for (int i = 0; i < NameBuf.Num(); i++)
                Joined += NameBuf[i];
            Pls.Names[Idx] = Joined;
        }
        RefreshSetup();
    }

    TArray<FString> BuildCustomPlaylist()
    {
        TArray<FString> Out;
        if (Cfg.bRacetrackFirst)
            Out.Add(SpRacetrack());
        for (int i = 0; i < PlPaths.Num(); i++)
        {
            bool bDup = (Cfg.bRacetrackFirst && PlPaths[i] == SpRacetrack()) || (Cfg.bCreditsLast && PlPaths[i] == SpCredits());
            if (!bDup)
                Out.Add(PlPaths[i]);
        }
        if (Cfg.bCreditsLast)
            Out.Add(SpCredits());
        return Out;
    }

    // CHALLENGE: 5 random ticked levels that have a recorded best; target = best + a tier-scaled margin.
    TArray<FString> BuildChallenge()
    {
        ChallengeTargets.Empty();
        TArray<FString> Pool;
        TArray<FString> All = TabList();
        for (int i = 0; i < All.Num(); i++)
        {
            if (!IsExcluded(All[i]) && All[i] != SpRacetrack() && All[i] != SpCredits() && SpGameBestMs(All[i]) > 0)
                Pool.Add(All[i]);
        }
        for (int i = Pool.Num() - 1; i > 0; i--)
        {
            int j = Math::RandRange(0, i);
            FString Tmp = Pool[i];
            Pool[i] = Pool[j];
            Pool[j] = Tmp;
        }
        int Lo = 30;
        int Hi = 60;
        if (Cfg.Tier == 0)
        {
            Lo = 80;
            Hi = 120;
        }
        else if (Cfg.Tier == 2)
        {
            Lo = 0;
            Hi = 20;
        }
        TArray<FString> Out;
        for (int i = 0; i < Pool.Num() && i < 5; i++)
        {
            Out.Add(Pool[i]);
            int B = SpGameBestMs(Pool[i]);
            int Tenths = Math::RandRange(Lo, Hi);
            int Margin = Math::FloorToInt(B * Tenths / 1000.0);
            if (Margin < 1000)
                Margin = 1000;
            ChallengeTargets.Add(B + Margin);
        }
        return Out;
    }

    // ---- run start / save slot --------------------------------------------------------

    void Status(FString Text)
    {
        if (ShuffleEntry != nullptr)
            SetLabel(ShuffleEntry, Text);
    }

    UShufflePercentSave LoadRun()
    {
        return Cast<UShufflePercentSave>(Gameplay::LoadGameFromSlot("ShufflePercentRun", 0));
    }

    void SaveRun(UShufflePercentSave Run)
    {
        Gameplay::SaveGameToSlot(Run, "ShufflePercentRun", 0);
    }

    void StartRun()
    {
        if (Cfg == nullptr)
            Cfg = LoadCfg();
        TArray<FString> Maps;
        if (Cfg.bPlaylist)
            Maps = BuildCustomPlaylist();
        else if (Cfg.bChallenge)
            Maps = BuildChallenge();
        else
            Maps = BuildPlaylist();
        if (Maps.Num() == 0)
        {
            Status(Cfg.bChallenge ? "CHALLENGE (no levels with a best)" : "SHUFFLE% (no levels)");
            return;
        }

        UShufflePercentSave Run = Cast<UShufflePercentSave>(Gameplay::CreateSaveGameObject(TSubclassOf<USaveGame>(UShufflePercentSave::StaticClass())));
        if (Run == nullptr)
        {
            Status("SHUFFLE% ERROR");
            return;
        }
        Run.Order = Maps;
        Run.bChallenge = Cfg.bChallenge;
        Run.bOrdered = Cfg.bPlaylist;
        if (Cfg.bPlaylist && Pls != nullptr && Cfg.PlIndex >= 0 && Cfg.PlIndex < Pls.Names.Num())
            Run.PlayName = Pls.Names[Cfg.PlIndex];
        if (Cfg.bChallenge)
            Run.TargetMs = ChallengeTargets;
        Run.Index = 0;
        Run.bActive = true;
        Run.AccumSeconds = 0;
        Run.LevelBankedSeconds = 0;
        Run.LevelBankedIndex = -1;
        Run.LevelResets = 0;
        Run.RunId = FDateTime::UtcNow().ToString();
        FString OrderText = "";
        for (int i = 0; i < Maps.Num(); i++)
        {
            FString Short = Maps[i].Replace("/Game/Levels/Gold/", "").Replace("/Game/Levels/DemoConapt/", "");
            if (i > 0)
                OrderText += ";";
            OrderText += Short;
        }
        FString RunId = Run.RunId;
        LogEntry(f"v1|RUN|{RunId}|{RunId}|{OrderText}");
        if (!Gameplay::SaveGameToSlot(Run, "ShufflePercentRun", 0))
        {
            Status("SHUFFLE% SAVE ERROR");
            return;
        }
        SpOpen(Maps[0]);
    }

    // ---- main menu button -------------------------------------------------------------

    UFUNCTION()
    void PollMainMenu()
    {
        TArray<UUserWidget> Menus;
        Widget::GetAllWidgetsOfClass(Menus, UUserWidget::StaticClass(), false);
        for (int i = 0; i < Menus.Num(); i++)
        {
            UUserWidget Menu = Menus[i];
            if (Menu == nullptr || Menu == InjectedMenu)
                continue;
            if (!Menu.GetClass().GetName().ToString().Contains("MainMenu"))
                continue;
            if (InjectInto(Menu))
                InjectedMenu = Menu;
        }
    }

    UFUNCTION()
    void OnShuffleClicked()
    {
        if (!bSetupOpen)
            OpenSetup();
    }

    bool InjectInto(UUserWidget Menu)
    {
        TArray<UWidget> All;
        Menu.GetAllWidgets(All);
        UUserWidget Template = FindByLayout(All);
        if (Template == nullptr)
            return false;
        UPanelWidget Container = Template.GetParent();
        if (Container == nullptr)
            return false;
        for (int i = 0; i < Container.GetChildrenCount(); i++)
        {
            if (GetLabel(Container.GetChildAt(i)).ToUpper() == "SHUFFLE%")
                return true;
        }

        TSubclassOf<UUserWidget> EntryClass = TSubclassOf<UUserWidget>(Template.GetClass());
        ShuffleEntry = WidgetBlueprint::CreateWidget(EntryClass, Gameplay::GetPlayerController(0));
        if (ShuffleEntry == nullptr)
            return false;
        SetLabel(ShuffleEntry, "SHUFFLE%");
        TArray<UWidget> Inner;
        ShuffleEntry.GetAllWidgets(Inner);
        for (int i = 0; i < Inner.Num(); i++)
        {
            UButton Button = Cast<UButton>(Inner[i]);
            if (Button != nullptr)
                Button.OnClicked.AddUFunction(this, n"OnShuffleClicked");
        }
        CopySlotLayout(Template.Slot, Container.AddChild(ShuffleEntry));
        System::SetTimer(this, n"TintButton", 0.06, true);
        return true;
    }

    // The main-menu button slowly drifts through light pastel colours.
    UTextBlock ShuffleText;

    UFUNCTION()
    void TintButton()
    {
        if (ShuffleEntry == nullptr)
        {
            System::ClearTimer(this, "TintButton");
            return;
        }
        if (ShuffleText == nullptr)
        {
            TArray<UWidget> Inner;
            ShuffleEntry.GetAllWidgets(Inner);
            for (int i = 0; i < Inner.Num() && ShuffleText == nullptr; i++)
                ShuffleText = Cast<UTextBlock>(Inner[i]);
            if (ShuffleText == nullptr)
                return;
        }
        float64 T = Gameplay::GetRealTimeSeconds() * 0.5;
        FLinearColor C = FLinearColor(0.80 + 0.20 * Math::Sin(T), 0.80 + 0.20 * Math::Sin(T + 2.094), 0.80 + 0.20 * Math::Sin(T + 4.189), 1.0);
        ShuffleText.SetColorAndOpacity(FSlateColor(C));
    }

    // The vertical box holding the most visible same-class labelled buttons (at least 4).
    UUserWidget FindByLayout(TArray<UWidget> All)
    {
        UUserWidget Best;
        int BestCount = 0;
        for (int i = 0; i < All.Num(); i++)
        {
            UVerticalBox Box = Cast<UVerticalBox>(All[i]);
            if (Box == nullptr)
                continue;
            int Count = Box.GetChildrenCount();
            for (int c = 0; c < Count; c++)
            {
                UUserWidget First = Cast<UUserWidget>(Box.GetChildAt(c));
                if (First == nullptr || !IsShown(First))
                    continue;
                TArray<UUserWidget> Same;
                for (int k = 0; k < Count; k++)
                {
                    UUserWidget Other = Cast<UUserWidget>(Box.GetChildAt(k));
                    if (Other == nullptr || !IsShown(Other) || Other.GetClass() != First.GetClass())
                        continue;
                    if (GetLabel(Other).TrimStartAndEnd().IsEmpty())
                        continue;
                    Same.Add(Other);
                }
                if (Same.Num() >= 4 && Same.Num() > BestCount)
                {
                    BestCount = Same.Num();
                    Best = Same[Same.Num() - 1];
                }
                break;
            }
        }
        return Best;
    }

    bool IsShown(UWidget Item)
    {
        ESlateVisibility Vis = Item.GetVisibility();
        return Vis != ESlateVisibility::Collapsed && Vis != ESlateVisibility::Hidden;
    }

    FString GetLabel(UWidget Item)
    {
        UTextBlock Direct = Cast<UTextBlock>(Item);
        if (Direct != nullptr)
            return Direct.GetText().ToString();
        UUserWidget User = Cast<UUserWidget>(Item);
        if (User == nullptr)
            return "";
        TArray<UWidget> Inner;
        User.GetAllWidgets(Inner);
        for (int i = 0; i < Inner.Num(); i++)
        {
            UTextBlock Text = Cast<UTextBlock>(Inner[i]);
            if (Text != nullptr)
                return Text.GetText().ToString();
        }
        return "";
    }

    void SetLabel(UUserWidget Entry, FString Label)
    {
        TArray<UWidget> Inner;
        Entry.GetAllWidgets(Inner);
        for (int i = 0; i < Inner.Num(); i++)
        {
            UTextBlock Text = Cast<UTextBlock>(Inner[i]);
            if (Text != nullptr)
                Text.SetText(FText::FromString(Label));
        }
    }

    void CopySlotLayout(UPanelSlot From, UPanelSlot To)
    {
        UVerticalBoxSlot Src = Cast<UVerticalBoxSlot>(From);
        UVerticalBoxSlot Dst = Cast<UVerticalBoxSlot>(To);
        if (Src == nullptr || Dst == nullptr)
            return;
        Dst.SetPadding(Src.Padding);
        Dst.SetHorizontalAlignment(Src.HorizontalAlignment);
        Dst.SetVerticalAlignment(Src.VerticalAlignment);
        Dst.SetSize(Src.Size);
    }
}
