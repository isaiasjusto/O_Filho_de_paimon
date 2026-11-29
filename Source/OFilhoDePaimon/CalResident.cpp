#include "CalResident.h"

#include "Camera/PlayerCameraManager.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "PaperFlipbook.h"
#include "PaperFlipbookComponent.h"
#include "NavigationSystem.h"
#include "NavigationPath.h"

ACalResident::ACalResident()
{
    PrimaryActorTick.bCanEverTick = true;
    Figure = CreateDefaultSubobject<UPaperFlipbookComponent>(TEXT("Figure"));
    SetRootComponent(Figure);
    Figure->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    Figure->SetCastShadow(true);
    Figure->Stop();
}

void ACalResident::BeginPlay()
{
    Super::BeginPlay();
    Home = GetActorLocation();
    Pause = 0.5f + FMath::Abs(FMath::Sin(Home.X * .01f)) * 2.4f;
    Figure->SetFlipbook(Idle);
}

void ACalResident::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    APlayerController* Controller = GetWorld()->GetFirstPlayerController();
    if (!Controller || !Controller->GetPawn() || !Controller->PlayerCameraManager)
    {
        return;
    }

    const FRotator CameraYaw(0.0, Controller->PlayerCameraManager->GetCameraRotation().Yaw, 0.0);
    const FVector Right = FRotationMatrix(CameraYaw).GetUnitAxis(EAxis::Y);
    const FVector Player = Controller->GetPawn()->GetActorLocation();
    const FVector Current = GetActorLocation();
    const float PlayerDistance = FVector::Dist2D(Player, Current);
    const FVector Goal = bCompanion ? Player - CameraYaw.Vector() * 68.0 - Right * 65.0
        : (Home + (bReturning ? FVector::ZeroVector : RouteOffset));
    const double Now = GetWorld()->GetTimeSeconds();
    if (!bCompanion && !RouteOffset.IsNearlyZero() && PlayerDistance < 4500.0 &&
        (bPathReturning != bReturning || (RoutePath.IsEmpty() && Now >= NextPathCheck)))
    {
        bPathReturning = bReturning;
        NextPathCheck = Now+3.0;
        RoutePath.Reset();
        RoutePathStep = 0;
        UNavigationPath* Path = UNavigationSystemV1::FindPathToLocationSynchronously(GetWorld(),Current,Goal);
        if (Path && Path->IsValid() && !Path->IsPartial() && Path->PathPoints.Num()>1)
        {
            RoutePath=Path->PathPoints;
            RoutePathStep=1;
            UE_LOG(LogTemp,Verbose,TEXT("CAL_NPC_NAV %s %d"),*DialogueId.ToString(),RoutePath.Num());
        }
    }
    while (RoutePath.IsValidIndex(RoutePathStep) &&
        FVector::DistSquared2D(Current,RoutePath[RoutePathStep])<FMath::Square(30.0))
    {
        ++RoutePathStep;
    }

    FVector Direction = (RoutePath.IsValidIndex(RoutePathStep) ? RoutePath[RoutePathStep] : Goal) - Current;
    Direction.Z = 0;
    const float Distance = Direction.Size();
    const bool bFollowing = bCompanion && PlayerDistance > 147.0f && PlayerDistance < 2200.0f;
    const bool bOnRoute = !bCompanion && !RouteOffset.IsNearlyZero() && PlayerDistance > 105.0f;
    Pause = FMath::Max(0.0f, Pause - DeltaSeconds);
    float Step = 0.0f;
    if (!bConversing && (bFollowing || bOnRoute) && Pause <= 0.0f)
    {
        if (Distance < 16.0f && bOnRoute)
        {
            bReturning = !bReturning;
            Pause = bReturning ? 2.9f : 1.4f;
        }
        else if (Distance > 16.0f)
        {
            Step = FMath::Min(Distance, DeltaSeconds * (bCompanion && PlayerDistance > 320.0f ? 288.0f : 112.0f));
            const FVector Proposed = Current + Direction.GetSafeNormal() * Step;
            FHitResult Ground;
            FCollisionQueryParams Query(SCENE_QUERY_STAT(CalResidentFloor), false, this);
            Query.AddIgnoredActor(Controller->GetPawn());
            if (GetWorld()->LineTraceSingleByChannel(Ground, Proposed + FVector(0,0,60),
                Proposed - FVector(0,0,55), ECC_Visibility, Query) && Ground.ImpactNormal.Z > .64f)
            {
                SetActorLocation(FVector(Proposed.X, Proposed.Y, Ground.ImpactPoint.Z + 1.4f));
                bCameraFacingRight = FVector::DotProduct(Direction, Right) >= 0.0;
            }
            else
            {
                Step = 0.0f;
                if (bOnRoute)
                {
                    bReturning = !bReturning;
                    Pause = 1.5f;
                }
            }
        }
    }
    else if (PlayerDistance < 105.0f)
    {
        bCameraFacingRight = FVector::DotProduct(Player - Current, Right) >= 0.0;
    }

    Figure->SetWorldRotation(CameraYaw + FRotator(0.0, 90.0, 0.0));
    Figure->SetWorldScale3D(FVector(bCameraFacingRight ? FigureScale : -FigureScale, FigureScale, FigureScale));
    UPaperFlipbook* Clip = Step > 0.0f && Walk ? Walk.Get() : Idle.Get();
    if (Clip != Figure->GetFlipbook())
    {
        Figure->SetFlipbook(Clip);
        Figure->Stop();
    }
    if (Clip && Step > 0.0f)
    {
        Phase = FMath::Frac(Phase + Step / 106.0f);
        Figure->SetPlaybackPosition(Clip->GetTotalDuration() * Phase, false);
    }
}
