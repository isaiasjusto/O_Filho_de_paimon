#include "CoastCharacter.h"
#include "Animation/AnimSequence.h"
#include "Components/SkeletalMeshComponent.h"
#include "Engine/SkeletalMesh.h"
#include "Misc/CommandLine.h"
#include "Misc/Parse.h"
#include "PaperFlipbookComponent.h"

void ACoastCharacter::EnableModelComparison()
{
    if (!FParse::Param(FCommandLine::Get(),TEXT("CalRavio3D"))) { return; }
    USkeletalMesh* Model = LoadObject<USkeletalMesh>(nullptr,
        TEXT("/Game/Phase4/Ravio/SK_RavioOptB.SK_RavioOptB"));
    if (!Model || !Model->GetSkeleton()) { UE_LOG(LogTemp, Error, TEXT("CAL_RAVIO_3D_MISSING")); return; }

    for (const TCHAR* Motion : {TEXT("Idle"),TEXT("Walk"),TEXT("Run"),TEXT("Talk")})
    {
        const FString Name = FString(TEXT("AN_RavioOptB_")) + Motion;
        UAnimSequence* Clip = LoadObject<UAnimSequence>(nullptr,*(TEXT("/Game/Phase4/Ravio/") + Name + TEXT(".") + Name));
        if (!Clip || Clip->GetSkeleton() != Model->GetSkeleton())
        {
            UE_LOG(LogTemp, Error, TEXT("CAL_RAVIO_3D_NO_CLIP %s"), Motion);
            ComparisonClips.Reset();
            return;
        }
        ComparisonClips.Add(Clip);
    }
    bComparisonModelActive = true;
    ComparisonModel->SetSkeletalMeshAsset(Model);
    int32 FinishesApplied = 0;
    for (int32 Index=0; Index<Model->GetMaterials().Num(); ++Index)
    {
        const FSkeletalMaterial& Slot=Model->GetMaterials()[Index];
        const FString Finish=TEXT("M_Ravio_")+Slot.MaterialSlotName.ToString();
        if (UMaterialInterface* Surface=LoadObject<UMaterialInterface>(nullptr,*(TEXT("/Game/Phase4/Ravio/")+Finish+TEXT(".")+Finish)))
        {
            ComparisonModel->SetMaterial(Index,Surface);
            ++FinishesApplied;
        }
    }
    UE_LOG(LogTemp,Display,TEXT("CAL_RAVIO_3D_SURFACES %d"),FinishesApplied);
    ComparisonModel->SetRelativeScale3D(FVector(.83));
    ComparisonModel->SetVisibility(true);
    ComparisonModel->SetCastShadow(true);
    Figure->SetVisibility(false);
    Figure->SetCastShadow(false);
    UE_LOG(LogTemp, Display, TEXT("CAL_RAVIO_3D_ACTIVE bones=%d"), ComparisonModel->GetNumBones());
}

void ACoastCharacter::UpdateComparisonAnimation(float FigureYaw, bool bWalking, bool bRunning)
{
    if (!bComparisonModelActive) { return; }
    const float Heading = bHasTravelHeading ? TravelHeading.Rotation().Yaw : FigureYaw+180.0f;
    const FRotator Target(0,Heading-90.0f,0);
    ComparisonModel->SetWorldRotation(FMath::RInterpTo(ComparisonModel->GetComponentRotation(), Target, GetWorld()->GetDeltaSeconds(), 17.0f));
    const int32 Index = HasDialogue() ? 3 : bRunning ? 2 : bWalking ? 1 : 0;
    UAnimSequence* Clip = ComparisonClips[Index];
    if (Clip != ActiveComparisonClip)
    {
        ComparisonModel->PlayAnimation(Clip,true);
        ActiveComparisonClip = Clip;
        UE_LOG(LogTemp, Verbose, TEXT("CAL_RAVIO_3D_CLIP %d"), Index);
    }
    const float Duration = Clip->GetPlayLength();
    if (bWalking && !HasDialogue()) { ComparisonModel->SetPosition(StridePhase*Duration,false); }
}
