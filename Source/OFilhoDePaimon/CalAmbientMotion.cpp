#include "CalAmbientMotion.h"

#include "Camera/PlayerCameraManager.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"

ACalAmbientMotion::ACalAmbientMotion()
{
    PrimaryActorTick.bCanEverTick = true;
    Figures = CreateDefaultSubobject<UInstancedStaticMeshComponent>(TEXT("Figures"));
    SetRootComponent(Figures);
    Figures->SetMobility(EComponentMobility::Movable);
    Figures->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    Figures->SetCastShadow(false);
    Figures->SetCanEverAffectNavigation(false);
}

void ACalAmbientMotion::BeginPlay()
{
    Super::BeginPlay();
    if (!FigureMesh)
    {
        SetActorTickEnabled(false);
        return;
    }
    Figures->SetStaticMesh(FigureMesh);
    if (FigureMaterial)
    {
        Figures->SetMaterial(0,FigureMaterial);
    }
    const int32 Count = bHearth ? 15 : 4;
    for (int32 Index=0; Index<Count; ++Index)
    {
        Figures->AddInstance(FTransform::Identity);
    }
}

void ACalAmbientMotion::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);
    Elapsed += DeltaSeconds;
    const APlayerController* Player = GetWorld()->GetFirstPlayerController();
    if (!Player || !Player->PlayerCameraManager || FVector::DistSquared(Player->PlayerCameraManager->GetCameraLocation(),
        GetActorLocation()) > FMath::Square(bHearth ? 2400.0 : 12000.0))
    {
        return;
    }
    TArray<FTransform,TInlineAllocator<16>> Transforms;
    for (int32 Index=0; Index<Figures->GetInstanceCount(); ++Index)
    {
        const double Seed = Index*2.3999632297;
        if (bHearth)
        {
            const double T=FMath::Fmod(Elapsed*(.38+Index*.014)+Index*.137,1.0);
            const FVector Position(FMath::Sin(Seed)*26 + FMath::Sin(Seed+Elapsed*1.9)*T*12,
                FMath::Cos(Seed)*20 + 17*T, 3+T*93);
            const double Scale = (.012 + .0025*FMath::Sin(Seed))*(1-T*.83);
            Transforms.Emplace(FQuat::Identity,Position,FVector(Scale));
        }
        else
        {
            const double A=Elapsed*(.26+Index*.013)+Seed;
            const double R=290+Index*118;
            const FVector Position(FMath::Cos(A)*R,FMath::Sin(A)*R*.72,Index*40+FMath::Sin(A*2)*42);
            const double Yaw=FMath::RadiansToDegrees(FMath::Atan2(FMath::Cos(A)*.72,-FMath::Sin(A)));
            const FRotator Rotation(FMath::Sin(A*2)*8,Yaw,FMath::Sin(Elapsed*9.4+Seed)*14);
            Transforms.Emplace(Rotation,Position,FVector(.73 + Index*.08));
        }
    }
    for (int32 Index=0; Index<Transforms.Num(); ++Index)
    {
        Figures->UpdateInstanceTransform(Index,Transforms[Index],false,Index==Transforms.Num()-1,true);
    }
}
