#include "CoastCharacter.h"

#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "EnhancedInputComponent.h"
#include "EnhancedInputSubsystems.h"
#include "Engine/LocalPlayer.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "GameFramework/SpringArmComponent.h"
#include "InputAction.h"
#include "InputCoreTypes.h"
#include "InputMappingContext.h"
#include "InputModifiers.h"
#include "PaperFlipbook.h"
#include "PaperFlipbookComponent.h"

namespace
{
constexpr float WalkSpeed = 225.0f;
constexpr float RunSpeed = 385.0f;
}

ACoastCharacter::ACoastCharacter()
{
    PrimaryActorTick.bCanEverTick = true;
    GetCapsuleComponent()->InitCapsuleSize(27.0f, 73.0f);
    GetCharacterMovement()->MaxWalkSpeed = WalkSpeed;
    GetCharacterMovement()->MaxAcceleration = 1350.0f;
    GetCharacterMovement()->BrakingDecelerationWalking = 1550.0f;

    Figure = CreateDefaultSubobject<UPaperFlipbookComponent>(TEXT("Figure"));
    Figure->SetupAttachment(RootComponent);
    Figure->SetRelativeLocation(FVector(0.0, 0.0, -73.0));
    Figure->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    Figure->SetCastShadow(true);
    Figure->Stop();

    CameraBoom = CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));
    CameraBoom->SetupAttachment(RootComponent);
    CameraBoom->SetUsingAbsoluteRotation(true);
    CameraBoom->SetRelativeRotation(FRotator(-28.0, -35.0, 0.0));
    CameraBoom->TargetArmLength = 1050.0f;
    CameraBoom->bEnableCameraLag = true;
    CameraBoom->CameraLagSpeed = 5.2f;

    Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
    Camera->SetupAttachment(CameraBoom, USpringArmComponent::SocketName);
    Camera->SetFieldOfView(38.0f);
}

void ACoastCharacter::CreateInput()
{
    if (InputContext)
    {
        return;
    }

    InputContext = NewObject<UInputMappingContext>(this);
    MoveAction = NewObject<UInputAction>(this);
    RunAction = NewObject<UInputAction>(this);
    InteractAction = NewObject<UInputAction>(this);
    MoveAction->ValueType = EInputActionValueType::Axis2D;

    const auto MapDirection = [this](const FKey& Key, bool bVertical, bool bNegative)
    {
        FEnhancedActionKeyMapping& Mapping = InputContext->MapKey(MoveAction, Key);
        if (bVertical)
        {
            auto* Swizzle = NewObject<UInputModifierSwizzleAxis>(InputContext);
            Swizzle->Order = EInputAxisSwizzle::YXZ;
            Mapping.Modifiers.Add(Swizzle);
        }
        if (bNegative)
        {
            Mapping.Modifiers.Add(NewObject<UInputModifierNegate>(InputContext));
        }
    };

    for (const FKey& Key : {EKeys::W, EKeys::Up}) { MapDirection(Key, true, false); }
    for (const FKey& Key : {EKeys::S, EKeys::Down}) { MapDirection(Key, true, true); }
    for (const FKey& Key : {EKeys::A, EKeys::Left}) { MapDirection(Key, false, true); }
    for (const FKey& Key : {EKeys::D, EKeys::Right}) { MapDirection(Key, false, false); }
    InputContext->MapKey(MoveAction, EKeys::Gamepad_Left2D);
    InputContext->MapKey(RunAction, EKeys::LeftShift);
    InputContext->MapKey(InteractAction, EKeys::E);
}

void ACoastCharacter::PawnClientRestart()
{
    Super::PawnClientRestart();
    CreateInput();
    if (const APlayerController* Player = Cast<APlayerController>(GetController()))
    {
        if (auto* Input = ULocalPlayer::GetSubsystem<UEnhancedInputLocalPlayerSubsystem>(Player->GetLocalPlayer()))
        {
            Input->RemoveMappingContext(InputContext);
            Input->AddMappingContext(InputContext, 0);
        }
    }
}

void ACoastCharacter::UnPossessed()
{
    if (const APlayerController* Player = Cast<APlayerController>(GetController()))
    {
        if (auto* Input = ULocalPlayer::GetSubsystem<UEnhancedInputLocalPlayerSubsystem>(Player->GetLocalPlayer()))
        {
            Input->RemoveMappingContext(InputContext);
        }
    }
    StopRun();
    Super::UnPossessed();
}

void ACoastCharacter::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
    Super::SetupPlayerInputComponent(PlayerInputComponent);
    CreateInput();
    if (auto* Input = Cast<UEnhancedInputComponent>(PlayerInputComponent))
    {
        Input->BindAction(MoveAction, ETriggerEvent::Triggered, this, &ACoastCharacter::Move);
        Input->BindAction(RunAction, ETriggerEvent::Started, this, &ACoastCharacter::StartRun);
        Input->BindAction(RunAction, ETriggerEvent::Completed, this, &ACoastCharacter::StopRun);
        Input->BindAction(RunAction, ETriggerEvent::Canceled, this, &ACoastCharacter::StopRun);
        Input->BindAction(InteractAction, ETriggerEvent::Started, this, &ACoastCharacter::OnInteract);
    }
}

void ACoastCharacter::Move(const FInputActionValue& Value)
{
    FVector2D Axis = Value.Get<FVector2D>();
    if (Axis.SizeSquared() > 1.0) { Axis.Normalize(); }
    const FRotator ViewYaw(0.0, Camera->GetComponentRotation().Yaw, 0.0);
    AddMovementInput(ViewYaw.Vector(), Axis.Y);
    AddMovementInput(FRotationMatrix(ViewYaw).GetUnitAxis(EAxis::Y), Axis.X);
}

void ACoastCharacter::StartRun()
{
    bRunRequested = true;
    GetCharacterMovement()->MaxWalkSpeed = RunSpeed;
}

void ACoastCharacter::StopRun()
{
    bRunRequested = false;
    GetCharacterMovement()->MaxWalkSpeed = WalkSpeed;
}

void ACoastCharacter::Tick(float DeltaSeconds)
{
    Super::Tick(DeltaSeconds);

    const FVector Location = GetActorLocation();
    FVector Delta = bHasLastLocation ? Location - LastLocation : FVector::ZeroVector;
    bHasLastLocation = true;
    LastLocation = Location;
    Delta.Z = 0.0;

    const float Speed = GetVelocity().Size2D();
    const bool bWalking = Speed > 10.0f && Delta.SizeSquared() > 0.0025;
    const bool bRunning = bWalking && bRunRequested && Speed > WalkSpeed + 20.0f;
    const FRotator ViewYaw(0.0, Camera->GetComponentRotation().Yaw, 0.0);
    Figure->SetWorldRotation(ViewYaw + FRotator(0.0, 90.0, 0.0));

    if (bWalking)
    {
        const FVector Planar = ViewYaw.UnrotateVector(Delta);
        Facing = FMath::Abs(Planar.Y) > FMath::Abs(Planar.X)
            ? (Planar.Y < 0 ? ECoastFacing::West : ECoastFacing::East)
            : (Planar.X > 0 ? ECoastFacing::North : ECoastFacing::South);
        const float Stride = FMath::Max(1.0f, bRunning ? RunStrideCentimeters : WalkStrideCentimeters);
        StridePhase = FMath::Frac(StridePhase + Delta.Size2D() / Stride);
        IdleTime = 0.0f;
    }
    else
    {
        IdleTime += DeltaSeconds;
    }

    const FCoastDirectionArt* Art = DirectionArt.Find(Facing);
    if (!Art)
    {
        return;
    }

    UPaperFlipbook* Clip = bRunning && Art->Run ? Art->Run.Get()
        : (bWalking && Art->Walk ? Art->Walk.Get() : Art->Idle.Get());
    if (Figure->GetFlipbook() != Clip)
    {
        Figure->SetFlipbook(Clip);
        Figure->Stop();
    }
    if (Clip && Clip->GetTotalDuration() > 0.0f)
    {
        const float Duration = Clip->GetTotalDuration();
        const float Time = bWalking ? StridePhase * Duration : FMath::Fmod(IdleTime, Duration);
        Figure->SetPlaybackPosition(Time, false);
    }
}
