#include "CoastGameMode.h"

#include "CalHud.h"
#include "CoastCharacter.h"
#include "Camera/CameraActor.h"
#include "Engine/GameViewportClient.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/PlayerController.h"
#include "HAL/FileManager.h"
#include "Misc/CommandLine.h"
#include "Misc/Parse.h"
#include "Misc/Paths.h"
#include "Sound/SoundBase.h"
#include "TimerManager.h"

ACoastGameMode::ACoastGameMode()
{
    DefaultPawnClass = ACoastCharacter::StaticClass();
    HUDClass = ACalHud::StaticClass();
    PrimaryActorTick.bCanEverTick = true;
    PrimaryActorTick.bStartWithTickEnabled = false;
}

bool ACoastGameMode::SelectReviewCamera(APlayerController& Player, const FString& View) const
{
    if (View == TEXT("Player"))
    {
        return true;
    }
    const FName Tag(View.IsEmpty() ? TEXT("CalReviewCamera") : *(TEXT("CalReviewCamera_") + View));
    for (TActorIterator<ACameraActor> Camera(GetWorld()); Camera; ++Camera)
    {
        if (Camera->ActorHasTag(Tag))
        {
            Player.SetViewTarget(*Camera);
            return true;
        }
    }
    return false;
}

void ACoastGameMode::StartPlay()
{
    Super::StartPlay();

    APlayerController* Player = GetWorld()->GetFirstPlayerController();
    ACoastCharacter* Character = Player ? Cast<ACoastCharacter>(Player->GetPawn()) : nullptr;
    const bool bCity = GetWorld()->GetMapName().EndsWith(TEXT("L_BecoDaCal"));
    if (Character && bCity)
    {
        Character->EnableVillage();
        int32 Light = 1;
        FParse::Value(FCommandLine::Get(),TEXT("CalLight="),Light);
        ApplyVillageLighting(Light-1);
        const auto Sound = [](const TCHAR* Name)
        {
            const FString Path = FString::Printf(TEXT("/Game/BecoDaCal/Audio/%s.%s"),Name,Name);
            return LoadObject<USoundBase>(nullptr,*Path);
        };
        Character->SetFootstepSounds(Sound(TEXT("StepStone")),Sound(TEXT("StepWood")));
    }
    else if (Character)
    {
        const FName HarborTag(TEXT("CalReviewCamera_Street"));
        for (TActorIterator<ACameraActor> Camera(GetWorld()); Camera; ++Camera)
        {
            if (Camera->ActorHasTag(HarborTag))
            {
                Character->ConfigureHarborCamera();
                break;
            }
        }
    }

    if (bCity && FParse::Param(FCommandLine::Get(),TEXT("CalTourShots")))
    {
        SchedulePhase3Shots();
        return;
    }
    if (bCity && FParse::Param(FCommandLine::Get(),TEXT("CalOrbitAudit")))
    {
        bOrbitAudit = true;
        SetActorTickEnabled(true);
        return;
    }
    if (bCity && FParse::Param(FCommandLine::Get(),TEXT("CalBenchmark")))
    {
        bBenchmark = true;
        SetActorTickEnabled(true);
        return;
    }
    int32 Frames = 0;
    if (FParse::Value(FCommandLine::Get(), TEXT("CalReviewWalkFrames="), Frames))
    {
        if (!Character)
        {
            UE_LOG(LogTemp, Error, TEXT("CAL_WALK_PAWN_MISSING"));
            RequestEngineExit(TEXT("Cal walk pawn missing"));
            return;
        }
        FString View;
        FParse::Value(FCommandLine::Get(), TEXT("CalReviewTrack="), View);
        if (View == TEXT("Tavern") && bCity)
        {
            Track = EReviewTrack::Tavern;
        }
        else if (View == TEXT("Coast") && bCity)
        {
            if (!SelectReviewCamera(*Player, View))
            {
                UE_LOG(LogTemp, Error, TEXT("CAL_REVIEW_CAMERA_MISSING"));
                RequestEngineExit(TEXT("Missing Cal review camera"));
                return;
            }
            Track = EReviewTrack::Coast;
        }
        if (bCity && View == TEXT("Orbit")) { Track = EReviewTrack::Orbit; }
        if (bCity && View == TEXT("Dialogue")) { Track = EReviewTrack::Dialogue; }
        if (bCity && View == TEXT("Tour")) { Track = EReviewTrack::Tour; }
        WalkFrameCount = FMath::Clamp(Frames, 1, 1440);
        bReviewDry = FParse::Param(FCommandLine::Get(),TEXT("CalDry"));
        const bool bPhase3 = FParse::Param(FCommandLine::Get(),TEXT("CalPhase3"));
        const FString Folder = Track == EReviewTrack::Tavern ? (bPhase3 ? TEXT("Phase3Tavern") : TEXT("CityTavern"))
            : Track == EReviewTrack::Coast ? TEXT("CityCoast")
            : Track == EReviewTrack::Orbit ? TEXT("Phase3Orbit")
            : Track == EReviewTrack::Dialogue ? TEXT("Phase3Dialogue")
            : Track == EReviewTrack::Tour ? TEXT("Phase3Tour") : bCity ? TEXT("CityWalk") : TEXT("CalWalk");
        WalkDirectory = FPaths::ConvertRelativePathToFull(FPaths::ProjectSavedDir() / TEXT("Screenshots") / Folder);
        IFileManager::Get().MakeDirectory(*WalkDirectory, true);
        GetWorldTimerManager().SetTimer(ReviewTimer, [this, Weak = TWeakObjectPtr<ACoastCharacter>(Character)]()
        {
            if (ACoastCharacter* Pawn = Weak.Get())
            {
                StartRecording(*Pawn);
            }
        }, 2.0f, false);
        return;
    }

    FString ShotName;
    if (!FParse::Value(FCommandLine::Get(), TEXT("CalReviewShot="), ShotName))
    {
        return;
    }
    if (!Player || ShotName.IsEmpty() || FPaths::GetCleanFilename(ShotName) != ShotName)
    {
        UE_LOG(LogTemp, Error, TEXT("CAL_REVIEW_INVALID_REQUEST"));
        RequestEngineExit(TEXT("Invalid Cal review request"));
        return;
    }

    FString View;
    FParse::Value(FCommandLine::Get(), TEXT("CalReviewView="), View);
    if (!SelectReviewCamera(*Player, View))
    {
        UE_LOG(LogTemp, Error, TEXT("CAL_REVIEW_CAMERA_MISSING"));
        RequestEngineExit(TEXT("Missing Cal review camera"));
        return;
    }

    const FString Screenshot = FPaths::ConvertRelativePathToFull(
        FPaths::ProjectSavedDir() / TEXT("Screenshots") / (ShotName + TEXT(".png")));
    GetWorldTimerManager().SetTimer(ReviewTimer, [this, Screenshot]()
    {
        FScreenshotRequest::RequestScreenshot(Screenshot, false, false);
        GetWorldTimerManager().SetTimer(ReviewTimer, []()
        {
            RequestEngineExit(TEXT("Cal review capture complete"));
        }, 2.0f, false);
    }, 3.0f, false);
}

void ACoastGameMode::StartRecording(ACoastCharacter& Character)
{
    WalkStart = Character.GetActorLocation();
    TourPrevious=WalkStart;
    PreviousOrbitYaw = Character.GetOrbitYaw();
    if (Track == EReviewTrack::Tour)
    {
        Character.StartRun();
    }
    SetActorTickEnabled(true);
}

bool ACoastGameMode::WalkTowards(ACoastCharacter& Character, const FVector& Goal) const
{
    FVector Delta = Goal - Character.GetActorLocation();
    Delta.Z = 0;
    if (Delta.SizeSquared() <= FMath::Square(55.0f))
    {
        return true;
    }
    Character.AddMovementInput(Delta.GetSafeNormal());
    return false;
}

void ACoastGameMode::AdvanceTavernReview(ACoastCharacter& Character)
{
    if (!bReviewEntered)
    {
        if (WalkTowards(Character, FVector(0,-434,0)))
        {
            bReviewEntered = Character.TryVillageInteraction();
            ReviewArrival = Character.GetActorLocation();
        }
        return;
    }
    if (bReviewExited)
    {
        WalkTowards(Character, FVector(170,-690,0));
        return;
    }
    if (WalkLeg == 0)
    {
        if (WalkTowards(Character, ReviewArrival + FVector(0,336,0)))
        {
            WalkLeg = 1;
        }
        return;
    }
    if (CapturedWalkFrames > WalkFrameCount*.57f && WalkTowards(Character,ReviewArrival - FVector(0,79,0)))
    {
        bReviewExited = Character.TryVillageInteraction();
    }
}

void ACoastGameMode::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    APlayerController* Player = GetWorld()->GetFirstPlayerController();
    ACoastCharacter* Pawn = Player ? Cast<ACoastCharacter>(Player->GetPawn()) : nullptr;
    if (!Pawn)
    {
        UE_LOG(LogTemp, Error, TEXT("CAL_WALK_PAWN_MISSING"));
        RequestEngineExit(TEXT("Cal walk pawn missing"));
        return;
    }
    if (bOrbitAudit)
    {
        AdvanceOrbitAudit(*Pawn);
        return;
    }
    if (bBenchmark)
    {
        AdvanceBenchmark(*Pawn);
        return;
    }
    if (FScreenshotRequest::IsScreenshotRequested())
    {
        return;
    }
    if (CapturedWalkFrames == WalkFrameCount)
    {
        const FVector End = Pawn->GetActorLocation();
        UE_LOG(LogTemp, Display, TEXT("CAL_WALK_DISTANCE %.1f cm | start %s | end %s"),
            FVector::Dist2D(WalkStart,End), *WalkStart.ToCompactString(), *End.ToCompactString());
        if (Track == EReviewTrack::Tavern)
        {
            UE_LOG(LogTemp, Display, TEXT("CAL_TAVERN_ROUND_TRIP %s"),
                bReviewEntered && bReviewExited ? TEXT("yes") : TEXT("no"));
        }
        if (Track == EReviewTrack::Orbit)
        {
            UE_LOG(LogTemp,Display,TEXT("CAL_ORBIT degrees=%.1f collision_frames=%d"),OrbitDegrees,ObstructionFrames);
        }
        if (Track == EReviewTrack::Dialogue)
        {
            UE_LOG(LogTemp,Display,TEXT("CAL_DIALOGUES shown=%d"),DialoguesShown);
        }
        if (Track == EReviewTrack::Tour)
        {
            UE_LOG(LogTemp,Display,TEXT("CAL_TOUR_END waypoints=%d distance_m=%.2f"),WalkLeg,TourDistance*.01f);
        }
        RequestEngineExit(TEXT("Cal walk capture complete"));
        return;
    }

    if (Track == EReviewTrack::Tavern)
    {
        AdvanceTavernReview(*Pawn);
    }
    else if (Track == EReviewTrack::Walk)
    {
        if (GetWorld()->GetMapName().EndsWith(TEXT("L_BecoDaCal")))
        {
            const FVector Goals[] = {{700,-676,0},{981,-601,0},{1410,-810,0}};
            if (WalkLeg < UE_ARRAY_COUNT(Goals) && WalkTowards(*Pawn,Goals[WalkLeg]))
            {
                ++WalkLeg;
            }
        }
        else
        {
            Pawn->AddMovementInput(FVector::ForwardVector);
        }
    }

    AdvancePhase3Review(*Pawn);
    const FString Frame = FString::Printf(TEXT("Frame_%04d.png"), ++CapturedWalkFrames);
    if (!bReviewDry)
    {
        FScreenshotRequest::RequestScreenshot(WalkDirectory / Frame, Track == EReviewTrack::Dialogue, false);
    }
}
