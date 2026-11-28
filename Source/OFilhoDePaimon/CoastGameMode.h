#pragma once

#include "GameFramework/GameModeBase.h"
#include "CoastGameMode.generated.h"

class ACoastCharacter;
class APlayerController;

UCLASS()
class OFILHODEPAIMON_API ACoastGameMode : public AGameModeBase
{
    GENERATED_BODY()

public:
    ACoastGameMode();
    virtual void StartPlay() override;
    virtual void Tick(float DeltaSeconds) override;

private:
    enum class EReviewTrack : uint8 { Walk, Tavern, Coast };
    bool SelectReviewCamera(APlayerController& Player, const FString& View) const;
    void StartRecording(ACoastCharacter& Character);
    void AdvanceTavernReview(ACoastCharacter& Character);
    bool WalkTowards(ACoastCharacter& Character, const FVector& Goal) const;

    FTimerHandle ReviewTimer;
    FString WalkDirectory;
    FVector WalkStart = FVector::ZeroVector;
    FVector ReviewArrival = FVector::ZeroVector;
    EReviewTrack Track = EReviewTrack::Walk;
    int32 WalkFrameCount = 0;
    int32 CapturedWalkFrames = 0;
    int32 WalkLeg = 0;
    bool bReviewEntered = false;
    bool bReviewExited = false;
};
