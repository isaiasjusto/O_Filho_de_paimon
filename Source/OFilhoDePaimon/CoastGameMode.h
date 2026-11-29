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
    FText CycleVillageLighting();
    FText ApplyVillageLighting(int32 Preset);

private:
    enum class EReviewTrack : uint8 { Walk, Tavern, Coast, Orbit, Dialogue, Tour };
    bool SelectReviewCamera(APlayerController& Player, const FString& View) const;
    void StartRecording(ACoastCharacter& Character);
    void SchedulePhase3Shots();
    void AdvancePhase3Review(ACoastCharacter& Character);
    void AdvanceBenchmark(ACoastCharacter& Character);
    void AdvanceOrbitAudit(ACoastCharacter& Character);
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
    int32 LightingPreset = 0;
    int32 ShotIndex = 0;
    int32 ObstructionFrames = 0;
    int32 DialoguesShown = 0;
    float PreviousOrbitYaw = 0.0f;
    float OrbitDegrees = 0.0f;
    double BenchmarkTime = 0.0;
    double BenchmarkPrevious = 0.0;
    int32 BenchIndex = 0;
    bool bBenchmark = false;
    bool bOrbitAudit = false;
    bool bReviewDry = false;
    FVector TourPrevious = FVector::ZeroVector;
    float TourDistance = 0.0f;
    float TourClosest = TNumericLimits<float>::Max();
    int32 TourStalledFrames = 0;
    TArray<FVector> TourDetour;
    int32 TourDetourStep = 0;
    int32 AuditFrame = 0;
    int32 AuditSite = 0;
    int32 AuditHiddenFrames = 0;
    TArray<double> FrameMetrics;
    bool bReviewEntered = false;
    bool bReviewExited = false;
};
