using UnrealBuildTool;

public class OFilhoDePaimon : ModuleRules
{
    public OFilhoDePaimon(ReadOnlyTargetRules target) : base(target)
    {
        PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
        PublicDependencyModuleNames.AddRange(new[]
        {
            "Core", "CoreUObject", "Engine", "InputCore", "EnhancedInput", "Paper2D", "NavigationSystem",
        });
    }
}
