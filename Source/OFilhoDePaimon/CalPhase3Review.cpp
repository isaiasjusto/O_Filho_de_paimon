#include "CoastGameMode.h"

#include "CalResident.h"
#include "CoastCharacter.h"
#include "Engine/GameViewportClient.h"
#include "Camera/CameraComponent.h"
#include "EngineUtils.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "HAL/PlatformMemory.h"
#include "Misc/Paths.h"
#include "NavigationPath.h"
#include "NavigationSystem.h"
#include "TimerManager.h"

namespace
{
struct FReviewShot
{
    const TCHAR* Name;
    const TCHAR* Camera;
    int32 Light;
};

const FReviewShot Shots[] = {
    {TEXT("Panorama"),TEXT("Panorama"),0}, {TEXT("Entrada"),TEXT("Arrival"),0},
    {TEXT("Beco"),TEXT("Street"),0}, {TEXT("Praca"),TEXT("Square"),0},
    {TEXT("Porto"),TEXT("Port"),0}, {TEXT("Residencial"),TEXT("Homes"),0},
    {TEXT("Capela"),TEXT("Chapel"),0}, {TEXT("Saida"),TEXT("Exit"),0},
    {TEXT("Taverna"),TEXT("Interior"),0},
    {TEXT("Luz_A"),TEXT("Square"),0}, {TEXT("Luz_B"),TEXT("Square"),1}, {TEXT("Luz_C"),TEXT("Square"),2}
};

struct FVisitPoint
{
    FVector Point;
    const TCHAR* Zone = nullptr;
};

const FVisitPoint Tour[] = {
    {{-610,-530,0}},{{-1200,-423,0}},{{-1790,-334,0},TEXT("Entrada")},
    {{-1200,-423,0}},{{-610,-530,0}},{{60,-643,0},TEXT("Beco")},
    {{700,-660,0}},{{1380,-675,0}},{{1775,-576,0}},{{2200,-544,0}},
    {{2690,-751,0},TEXT("Praca")},{{2660,-904,0}},{{2672,-1190,0}},{{2800,-1440,0}},
    {{2935,-1710,0}},{{2935,-1980,0}},{{2935,-2275,0},TEXT("Porto")},
    {{2935,-1980,0}},{{2935,-1710,0}},{{2800,-1440,0}},{{2672,-1190,0}},{{2680,-860,0}},
    {{3410,-952,0}},{{3750,-1170,0}},{{3990,-1185,0}},{{4180,-1390,0},TEXT("Residencial")},{{4750,-1390,0}},
    {{5210,-1274,0}},{{5510,-1500,0},TEXT("Capela")},{{5510,-1680,0},TEXT("Degraus")},
    {{5510,-1510,0}},{{5960,-1375,0}},{{6770,-1550,0},TEXT("Saida")}
};
struct FBenchSite { const TCHAR* Name; FVector PawnPosition; };
const FBenchSite OrbitSites[] = {
    {TEXT("Beco"),{60,-668,115}}, {TEXT("Alameda"),{648,-130,127}},
    {TEXT("Praca"),{3150,-968,110}}, {TEXT("Porto"),{2935,-2275,126}},
    {TEXT("Residencial"),{4190,-1390,110}}, {TEXT("Degraus"),{5510,-1670,122}},
    {TEXT("Taverna"),{0,-465,120}}
};
const FBenchSite Bench[] = {
    {TEXT("Beco"),{60,-668,115}}, {TEXT("Praca"),{3150,-968,110}},
    {TEXT("Porto"),{2935,-2275,126}}, {TEXT("Residencial"),{4190,-1390,110}},
    {TEXT("Capela"),{5495,-1470,100}}
};
}

void ACoastGameMode::SchedulePhase3Shots()
{
    APlayerController* Player = GetWorld()->GetFirstPlayerController();
    if (!Player || ShotIndex >= UE_ARRAY_COUNT(Shots))
    {
        RequestEngineExit(TEXT("Phase 3 camera batch complete"));
        return;
    }
    const FReviewShot& Shot=Shots[ShotIndex++];
    if (!SelectReviewCamera(*Player,Shot.Camera))
    {
        UE_LOG(LogTemp,Error,TEXT("CAL_PHASE3_MISSING_CAMERA %s"),Shot.Camera);
        SchedulePhase3Shots();
        return;
    }
    ApplyVillageLighting(Shot.Light);
    const FString Path=FPaths::ConvertRelativePathToFull(FPaths::ProjectSavedDir()/TEXT("Screenshots")/
        (FString(TEXT("Phase3_"))+Shot.Name+TEXT(".png")));
    GetWorldTimerManager().SetTimer(ReviewTimer,[this,Path]()
    {
        FScreenshotRequest::RequestScreenshot(Path,false,false);
        GetWorldTimerManager().SetTimer(ReviewTimer,[this](){ SchedulePhase3Shots(); },.35f,false);
    },1.50f,false);
}

void ACoastGameMode::AdvancePhase3Review(ACoastCharacter& Character)
{
    if (Track == EReviewTrack::Tour)
    {
        const FVector Here=Character.GetActorLocation();
        const float Step=FVector::Dist2D(Here,TourPrevious);
        TourPrevious=Here;
        if (Step<180.0f)
        {
            TourDistance+=Step;
        }
        if (WalkLeg >= UE_ARRAY_COUNT(Tour))
        {
            return;
        }
        const FVector Destination=Tour[WalkLeg].Point;
        const float Distance=FVector::Dist2D(Here,Destination);
        if (Distance<55.0f)
        {
            if (Tour[WalkLeg].Zone)
            {
                UE_LOG(LogTemp,Display,TEXT("CAL_TOUR_REGION %s"),Tour[WalkLeg].Zone);
            }
            ++WalkLeg;
            TourClosest=TNumericLimits<float>::Max();
            TourStalledFrames=0;
            TourDetour.Reset();
            TourDetourStep=0;
            return;
        }
        if (Distance<TourClosest-5.0f)
        {
            TourClosest=Distance;
            TourStalledFrames=0;
        }
        if (++TourStalledFrames>=32 && !TourDetour.IsValidIndex(TourDetourStep))
        {
            TourStalledFrames=0;
            if (const UNavigationPath* Path = UNavigationSystemV1::FindPathToLocationSynchronously(
                GetWorld(),Here,FVector(Destination.X,Destination.Y,Here.Z)))
            {
                if (Path->IsValid() && !Path->IsPartial() && Path->PathPoints.Num()>1)
                {
                    TourDetour=Path->PathPoints;
                    TourDetourStep=1;
                }
            }
        }
        const bool bDetouring=TourDetour.IsValidIndex(TourDetourStep);
        if (WalkTowards(Character,bDetouring ? TourDetour[TourDetourStep] : Destination) && bDetouring)
        {
            ++TourDetourStep;
        }
        return;
    }
    if (Track == EReviewTrack::Orbit)
    {
        const float Yaw = Character.GetOrbitYaw();
        OrbitDegrees += FMath::Abs(FMath::FindDeltaAngleDegrees(PreviousOrbitYaw,Yaw));
        PreviousOrbitYaw = Yaw;
        ObstructionFrames += Character.HasCameraObstruction();
        if (CapturedWalkFrames+7 < WalkFrameCount)
        {
            Character.ApplyOrbitInput(FVector2D(.34,0),GetWorld()->GetDeltaSeconds(),false);
        }
        return;
    }
    if (Track != EReviewTrack::Dialogue)
    {
        return;
    }

    const int32 PartLength = FMath::Max(1,WalkFrameCount/3);
    const int32 Part = FMath::Min(CapturedWalkFrames/PartLength,2);
    const int32 Beat = CapturedWalkFrames % PartLength;
    const FName TestResidents[] = {TEXT("Ivo"),TEXT("Dalia"),TEXT("Amaro")};
    if (Beat == 0)
    {
        Character.CloseDialogue();
        for (TActorIterator<ACalResident> It(GetWorld()); It; ++It)
        {
            if (It->GetDialogueId() == TestResidents[Part])
            {
                const FVector At = It->GetActorLocation();
                const FVector Approach = At + FVector(0,99,85);
                if (Character.TeleportTo(Approach,Character.GetActorRotation()))
                {
                    Character.bHasLastLocation = false;
                    Character.GetCharacterMovement()->StopMovementImmediately();
                }
                break;
            }
        }
    }
    if (Beat == 16)
    {
        Character.TryResidentInteraction();
        if (Character.HasDialogue())
        {
            ++DialoguesShown;
        }
    }
    if (Beat == 37 || Beat == 60 || Beat == 80)
    {
        Character.TryResidentInteraction();
    }
    if (Beat == PartLength-3)
    {
        Character.CloseDialogue();
    }
}

void ACoastGameMode::AdvanceOrbitAudit(ACoastCharacter& Character)
{
    const FBenchSite& Site=OrbitSites[AuditSite];
    if (AuditFrame==0)
    {
        const bool bPlaced=Character.TeleportTo(Site.PawnPosition,Character.GetActorRotation());
        if (!bPlaced)
        {
            UE_LOG(LogTemp,Warning,TEXT("CAL_ORBIT_SITE_PLACEMENT %s failed"),Site.Name);
        }
        if (AuditSite == UE_ARRAY_COUNT(OrbitSites)-1 && !Character.TryVillageInteraction())
        {
            UE_LOG(LogTemp,Warning,TEXT("CAL_ORBIT_SITE_PLACEMENT Taverna door failed"));
        }
        Character.bHasLastLocation=false;
        Character.GetCharacterMovement()->StopMovementImmediately();
        PreviousOrbitYaw=Character.GetOrbitYaw();
        OrbitDegrees=0;
        ObstructionFrames=0;
        AuditHiddenFrames=0;
    }
    ++AuditFrame;
    if (AuditFrame>16)
    {
        const float Yaw=Character.GetOrbitYaw();
        OrbitDegrees+=FMath::Abs(FMath::FindDeltaAngleDegrees(PreviousOrbitYaw,Yaw));
        PreviousOrbitYaw=Yaw;
        ObstructionFrames+=Character.HasCameraObstruction();
        FCollisionQueryParams Query(SCENE_QUERY_STAT(CalAuditVisibility),false,&Character);
        const FVector Head=Character.GetActorLocation()+FVector(0,0,40);
        AuditHiddenFrames+=GetWorld()->LineTraceTestByChannel(Character.Camera->GetComponentLocation(),Head,ECC_Camera,Query);
        if (AuditFrame<208)
        {
            Character.ApplyOrbitInput(FVector2D(.37,0),GetWorld()->GetDeltaSeconds(),false);
        }
    }
    if (AuditFrame<218)
    {
        return;
    }
    UE_LOG(LogTemp,Display,TEXT("CAL_ORBIT_SITE %s degrees=%.1f collision=%d blocked_head=%d"),
        Site.Name,OrbitDegrees,ObstructionFrames,AuditHiddenFrames);
    AuditFrame=0;
    if (++AuditSite==UE_ARRAY_COUNT(OrbitSites))
    {
        RequestEngineExit(TEXT("Phase 3 orbit audit complete"));
    }
}

void ACoastGameMode::AdvanceBenchmark(ACoastCharacter& Character)
{
    const double Now = FPlatformTime::Seconds();
    if (BenchmarkTime == 0.0)
    {
        if (!Character.TeleportTo(Bench[BenchIndex].PawnPosition,Character.GetActorRotation()))
        {
            UE_LOG(LogTemp,Warning,TEXT("CAL_BENCH_PLACEMENT %s failed"),Bench[BenchIndex].Name);
        }
        Character.GetCharacterMovement()->StopMovementImmediately();
        Character.bHasLastLocation = false;
        BenchmarkTime=Now;
        BenchmarkPrevious=Now;
        return;
    }
    const double Elapsed=Now-BenchmarkTime;
    if (Elapsed>1.5)
    {
        FrameMetrics.Add((Now-BenchmarkPrevious)*1000.0);
    }
    BenchmarkPrevious=Now;
    if (bBenchmarkOrbit) { Character.ApplyOrbitInput(FVector2D(.13,0),GetWorld()->GetDeltaSeconds(),false); }
    if (Elapsed<BenchmarkSampleSeconds+1.5)
    {
        return;
    }

    if (!FrameMetrics.IsEmpty())
    {
        FrameMetrics.Sort();
        double Sum=0.0;
        for (const double Ms : FrameMetrics)
        {
            Sum+=Ms;
        }
        const double Mean=Sum/FrameMetrics.Num();
        const int32 P95=FMath::Min(FrameMetrics.Num()-1,FMath::FloorToInt(FrameMetrics.Num()*.95));
        const FPlatformMemoryStats Memory=FPlatformMemory::GetStats();
        UE_LOG(LogTemp,Display,TEXT("CAL_BENCH %s Frames=%d FPS=%.2f MeanMs=%.2f P95Ms=%.2f ProcessMiB=%.1f"),
            Bench[BenchIndex].Name,FrameMetrics.Num(),1000/Mean,Mean,FrameMetrics[P95],Memory.UsedPhysical/1048576.0);
    }
    FrameMetrics.Reset();
    BenchmarkTime=0.0;
    if (++BenchIndex == UE_ARRAY_COUNT(Bench))
    {
        RequestEngineExit(TEXT("Phase 3 benchmark complete"));
    }
}
