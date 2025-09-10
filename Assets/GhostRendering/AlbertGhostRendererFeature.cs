#if UNITY_EDITOR
using UnityEditor;
#endif
using System.Collections.Generic;
using System.Linq;
using Golems;
using UnityEngine;
using UnityEngine.Experimental.Rendering;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;
using UnityEngine.Rendering.RenderGraphModule;
using UnityEngine.Rendering.RenderGraphModule.Util;

public class AlbertGhostRendererFeature : ScriptableRendererFeature
{
    private class AlbertGhostRenderPass : ScriptableRenderPass
    {
        
        #region Ident Consts
        private const string k_AlbertGhostMemoryTex = "_AlbertGhostMemoryTex";
        private const string k_AlbertGhostMemoryBlurredTex = "_AlbertGhostMemoryBlurredTex";
        private const string k_PerGhostAlphaProperty = "_PerGhostAlpha";
        #endregion Ident Consts
        
        #region Shader Properties
        private readonly int k_PerGhostAlphaPropertyId = Shader.PropertyToID(k_PerGhostAlphaProperty);
        private readonly int m_LightDirectionID = Shader.PropertyToID("_LightDirection");
        private readonly int m_LightColourID = Shader.PropertyToID("_LightColour");
        private readonly int m_BlurResolution = Shader.PropertyToID("_BlurResolution");
        private readonly int m_BlurRadius = Shader.PropertyToID("_BlurRadius");
        private readonly int m_BlurDirectionX = Shader.PropertyToID("_BlurDirectionX");
        private readonly int m_BlurDirectionY = Shader.PropertyToID("_BlurDirectionY");
        
        private readonly int m_MemoryRenderTexID = Shader.PropertyToID(k_AlbertGhostMemoryTex);
        private readonly int m_BlurPassRenderTexID = Shader.PropertyToID(k_AlbertGhostMemoryBlurredTex);
        
        private readonly int RandomValueID = Shader.PropertyToID("RandomValue");
        private readonly int TimeLapseID = Shader.PropertyToID("TimeLapse");
        private readonly int EdgeValueID = Shader.PropertyToID("EdgeValue");
        private readonly int GlobalAlphaID = Shader.PropertyToID("GlobalAlpha");
        private readonly int OffsetRedXID = Shader.PropertyToID("OffsetRedX");
        private readonly int OffsetGreenXID = Shader.PropertyToID("OffsetGreenX");
        private readonly int OffsetBlueXID = Shader.PropertyToID("OffsetBlueX");
        private readonly int OffsetRedYID = Shader.PropertyToID("OffsetRedY");
        private readonly int OffsetGreenYID = Shader.PropertyToID("OffsetGreenY");
        private readonly int OffsetBlueYID = Shader.PropertyToID("OffsetBlueY");
        private readonly int BrightnessID = Shader.PropertyToID("Brightness");
        private readonly int ContrastID = Shader.PropertyToID("Contrast");
        #endregion
        
                
        /// <summary>
        /// All the actively registered GhostObjectBehaviours
        /// Passed down via GhostObject Collection
        /// </summary>
        private IList<GhostObjectBehaviour> m_GhostObjectBehaviours;

        private MaterialPropertyBlock m_MaterialPropertyBlock = new MaterialPropertyBlock();
        
        private AlbertGhostMemoryCompositeSettings m_AlbertGhostMemoryCompositeSettings;
        
        private Material m_MemoryMaterial;
        private Material m_BlurMaterial;

        private Camera m_Camera;
        private Vector3 m_LightDirection = new Vector3(1.0f, 1.0f, 0.0f);
        private Color m_LightColour = Color.white;
        
        /// <summary>
        /// The uniform Blur texture size, calculated from the current screen size
        /// </summary>
        private int m_BlurRes;
        
        /// <summary>
        /// Effects how far off centre each Blur sample becomes
        /// </summary>
        private float m_BlurRad = 1.5f;
        
        private const string k_Shader = "Hidden/AlbertGhostMemoryComposite";
        private AlbertGhostMemoryCompositeSettings m_Settings;
        private bool m_SettingsSet = false;
        private Material m_CompositeMat = null;
        private float m_Time = 0.0f;
        
        private class RenderPassData
        {
            internal Renderer[] Renderers;
            internal Material OverrideMaterial;
            internal bool UseMemoryMaterial;
            internal List<Material> ReplacementMemoryMaterials;
            internal float Alpha;
            internal TextureHandle OutputTexture;
        }

        private class BlurPassData
        {
            internal TextureHandle BlurBufferA;
            internal TextureHandle BlurBufferB;
        }

        private class BlitPassData
        {
            internal TextureHandle SourceTexture;
            internal Material BlitMaterial;
        }

        public class CustomData : ContextItem
        {
            public TextureHandle ColorTexture;
            public TextureHandle MaskTexture;

            public override void Reset()
            {
                ColorTexture = TextureHandle.nullHandle;
                MaskTexture = TextureHandle.nullHandle;
            }
        }

        public AlbertGhostRenderPass(List<GhostObjectBehaviour> ghostObjectBehaviours, Material memoryMaterial, Material blurMaterial, AlbertGhostMemoryCompositeSettings compositeSettings)
        {
            m_GhostObjectBehaviours = ghostObjectBehaviours;
            m_MemoryMaterial = memoryMaterial;
            m_BlurMaterial = blurMaterial;
            
            m_AlbertGhostMemoryCompositeSettings = compositeSettings;
            SetCompositeSettings(m_AlbertGhostMemoryCompositeSettings);
            m_CompositeMat = CoreUtils.CreateEngineMaterial(k_Shader);
            m_Time = 0.0f;
        }

        /// <summary>
        /// Sets Global and local variables used
        /// across various shaders in the process
        /// </summary>
        private void SetAllShaderParameters()
        {
            Shader.SetGlobalVector(m_LightDirectionID, m_LightDirection);
            Shader.SetGlobalColor(m_LightColourID, m_LightColour);
            Shader.SetGlobalFloat(m_BlurResolution, m_BlurRes);
            Shader.SetGlobalFloat(m_BlurRadius, m_BlurRad);
        }
        
        private void SetCompositeShaderParameters()
        {
            m_Time += Time.deltaTime;

            float random = Random.Range(0.0f, 1.0f);

            m_CompositeMat.SetFloat(RandomValueID, random);
            m_CompositeMat.SetFloat(TimeLapseID, m_Time);
            m_CompositeMat.SetFloat(EdgeValueID, m_Settings.EdgeValue);
            m_CompositeMat.SetFloat(GlobalAlphaID, m_Settings.Alpha);

            float ca_sin = m_Settings.ChromaticAberration * Mathf.Sin(m_Time * m_Settings.ChromaticAberrationSpeed);
            float ca_cos = m_Settings.ChromaticAberration * Mathf.Cos(m_Time * m_Settings.ChromaticAberrationSpeed);
            float ca_combo = (ca_sin + ca_cos);

            m_CompositeMat.SetFloat(OffsetRedXID, ca_sin);
            m_CompositeMat.SetFloat(OffsetGreenXID, ca_combo);
            m_CompositeMat.SetFloat(OffsetBlueXID, ca_cos);
            m_CompositeMat.SetFloat(OffsetRedYID, ca_sin);
            m_CompositeMat.SetFloat(OffsetGreenYID, ca_combo);
            m_CompositeMat.SetFloat(OffsetBlueYID, -ca_cos);

            m_CompositeMat.SetFloat(BrightnessID, m_Settings.Brightness);
            m_CompositeMat.SetFloat(ContrastID, m_Settings.Contrast);
        }
        
        public void SetCompositeSettings(AlbertGhostMemoryCompositeSettings settings)
        {
            m_Settings = settings;
            m_SettingsSet = m_Settings != null;
        }
        /// <summary>
        /// The number of Blur passes performed.
        /// This effects ALL objects rendered
        /// </summary>
#if UNITY_SWITCH
        private int m_BlurPasses = 0;
#else
        private int m_BlurPasses = 4;
#endif
        
        public bool HasSettings { get; private set; }

        //private GameSettings m_GameSettings;

        /// <summary>
        /// Used in DrawObjectsXYZ. We use this in conjunction with GetSharedMaterials.
        /// Avoids GC alloc from .sharedMaterials
        /// </summary>
        private readonly List<Material> m_SharedMaterials = new List<Material>();
                
#if UNITY_EDITOR
        private readonly HashSet<Renderer> m_EditorLoggedNullMaterialRenderers = new HashSet<Renderer>();
#endif
        
        public void SetSettings(AlbertGhostMemorySettings settings)
        {
            m_LightColour = settings.LightColour;
            m_LightDirection = settings.LightDirection;
            m_BlurRad = settings.BlurRadius;
            m_BlurRes = settings.BlurTextureResolution;

            HasSettings = true;
        }

        private void DrawGhostRenderer(RenderPassData passData, RasterGraphContext context)
        {
            context.cmd.ClearRenderTarget(true, true, Color.clear);
            foreach (var renderer in passData.Renderers.Where(renderer => renderer != null))
            {
                m_MaterialPropertyBlock.SetFloat(k_PerGhostAlphaPropertyId, passData.Alpha);
                renderer.SetPropertyBlock(m_MaterialPropertyBlock);

                m_SharedMaterials.Clear();
                renderer.GetSharedMaterials(m_SharedMaterials);

                if (m_SharedMaterials.Count > 0)
                {
                    //for (int m = 0, countm = materials.Length; m < countm; ++m)
                    for (int m = m_SharedMaterials.Count - 1, countm = 0; m >= countm; --m)
                    {
                        if (passData.UseMemoryMaterial)
                        {
                            if (passData.ReplacementMemoryMaterials != null &&
                                passData.ReplacementMemoryMaterials.Count > 0 &&
                                passData.ReplacementMemoryMaterials[m] != null)
                            {
                                context.cmd.DrawRenderer(renderer, passData.ReplacementMemoryMaterials[m], m, 0);
                            }
                            else
                            {
                                context.cmd.DrawRenderer(renderer,
                                    m_MemoryMaterial, m,
                                    0);
                            }
                        }
                        else
                        {
                            if (m_SharedMaterials[m] == null)
                            {
#if UNITY_EDITOR
                                if (!m_EditorLoggedNullMaterialRenderers.Contains(renderer))
                                {
                                    Debug.LogErrorFormat(renderer, "AlbertGhostMemory: renderer {0} with null material",
                                        renderer.name);
                                    m_EditorLoggedNullMaterialRenderers.Add(renderer);
                                }
#endif
                                continue;
                            }

                            context.cmd.DrawRenderer(renderer,
                                m_SharedMaterials[m], m,
                                0);
                        }
                    }
                }
                else
                {
                    if (passData.ReplacementMemoryMaterials != null && passData.ReplacementMemoryMaterials.Count > 0 &&
                        passData.ReplacementMemoryMaterials[0] != null)
                    {
                        context.cmd.DrawRenderer(renderer,
                            passData.UseMemoryMaterial
                                ? passData.ReplacementMemoryMaterials[0]
                                : renderer.sharedMaterial);
                    }
                    else
                    {
                        context.cmd.DrawRenderer(renderer,
                            passData.UseMemoryMaterial ? m_MemoryMaterial : renderer.sharedMaterial);
                    }
                }
            }
        }

        public override void RecordRenderGraph(RenderGraph renderGraph, ContextContainer frameData)
        {
            SetAllShaderParameters();
            if (m_GhostObjectBehaviours == null) return;
            
            var resourceData = frameData.Get<UniversalResourceData>();
            var cameraData = frameData.Get<UniversalCameraData>();

            if (cameraData.cameraType != CameraType.Game && cameraData.cameraType != CameraType.SceneView)
            {
                return;
            }
            
            //Adjust descriptor width/height based on your XR/Switch needs here
            var descriptor = resourceData.activeColorTexture.GetDescriptor(renderGraph);
            descriptor.name = "AlbertGhostRenderer_CompositeTemp";
            var compositeTempTexture = renderGraph.CreateTexture(descriptor);
            descriptor.depthBufferBits = 0;
            descriptor.name = "AlbertGhostRenderer_Color";
            var colorTexture = renderGraph.CreateTexture(descriptor);
            descriptor.format = GraphicsFormat.R8G8B8A8_UNorm;
            descriptor.name = "AlbertGhostRenderer_Mask";
            var maskTexture = renderGraph.CreateTexture(descriptor);
            descriptor.width = descriptor.height = m_BlurRes;
            descriptor.name = "AlbertGhostRenderer_BlurA";
            var blurBufferA = renderGraph.CreateTexture(descriptor);
            descriptor.name = "AlbertGhostRenderer_BlurB";
            var blurBufferB = renderGraph.CreateTexture(descriptor);
            
            Debug.LogError(m_GhostObjectBehaviours.Count);

            for (int i = 0, counti = m_GhostObjectBehaviours.Count; i < counti; ++i)
            {
                var ghostObjectBehaviour = m_GhostObjectBehaviours[i];
                if (ghostObjectBehaviour == null)
                {
                    continue;
                }

                var ghostObject = ghostObjectBehaviour.GhostObject;
                if (ghostObject == null)
                {
                    continue;
                }

                var renderers = ghostObject.Renderers;
                if (renderers == null)
                {
                    continue;
                }

                var alpha = ghostObjectBehaviour.Alpha;
                
                if (!ghostObjectBehaviour.IgnoreGlobalAlpha)
                {
                    alpha *= m_AlbertGhostMemoryCompositeSettings.Alpha;
                }

                //
                // No need to render anything if the Alpha for this GhostObject is 0. Although the final composite will not 
                // show anything we're wasting Draw calls drawing the Lit and Unlit(mask) versions of the Ghost Object Behaviours
                //
                if (alpha <= 0.0f) continue;

                //
                // Let everything know we're rendering something this Ghost pass
                //
                ++GhostObjectCollection.Instance.NumberOfObjectsRendered;

                using (var builder = renderGraph.AddRasterRenderPass<RenderPassData>("GhostPass_Default", out var passData))
                {
                    passData.Alpha = alpha;
                    passData.Renderers = renderers;
                    passData.ReplacementMemoryMaterials = ghostObjectBehaviour.ReplacementMemoryMaterials;
                    passData.UseMemoryMaterial = false;
                    passData.OutputTexture = colorTexture;

                    var customData = frameData.Create<CustomData>();
                    customData.ColorTexture = colorTexture;
                    
                    builder.SetRenderAttachment(passData.OutputTexture, 0);
                    builder.SetRenderAttachmentDepth(resourceData.activeDepthTexture, AccessFlags.Write);
                    
                    builder.SetGlobalTextureAfterPass(passData.OutputTexture, m_MemoryRenderTexID);
                    builder.AllowPassCulling(false);

                    builder.SetRenderFunc((RenderPassData data, RasterGraphContext context) =>
                        DrawGhostRenderer(data, context));
                }
                
                if (GhostObjectCollection.Instance.NumberOfObjectsRendered > 0)
                {
                    using (var builder = renderGraph.AddRasterRenderPass<RenderPassData>("GhostPass_Mask", out var passData))
                    {
                        passData.Alpha = alpha;
                        passData.Renderers = renderers;
                        passData.ReplacementMemoryMaterials = ghostObjectBehaviour.ReplacementMemoryMaterials;
                        passData.UseMemoryMaterial = true;
                        passData.OutputTexture = maskTexture;
                        
                        var customData = frameData.Get<CustomData>();
                        customData.MaskTexture = maskTexture;
                        
                        builder.SetRenderAttachment(passData.OutputTexture, 0);
                        builder.SetRenderAttachmentDepth(resourceData.activeDepthTexture, AccessFlags.Write);
                        builder.AllowPassCulling(false);

                        builder.SetRenderFunc((RenderPassData data, RasterGraphContext context) =>
                            DrawGhostRenderer(data, context));
                    }
                    
                    using (var builder = renderGraph.AddUnsafePass<BlurPassData>("GhostPass_Blur", out var passData))
                    {
                        var customData = frameData.Get<CustomData>();

                        passData.BlurBufferA = blurBufferA;
                        passData.BlurBufferB = blurBufferB;
                        
                        builder.UseTexture(customData.MaskTexture);
                        builder.UseTexture(passData.BlurBufferA, AccessFlags.ReadWrite);
                        builder.UseTexture(passData.BlurBufferB, AccessFlags.ReadWrite);
                        
                        builder.SetGlobalTextureAfterPass(blurBufferB, m_BlurPassRenderTexID);
                        builder.AllowPassCulling(false);
                        
                        builder.SetRenderFunc((BlurPassData passData, UnsafeGraphContext context) =>
                        {
                            var unsafeCmd = CommandBufferHelpers.GetNativeCommandBuffer(context.cmd);
                            for (int j = 0; j < m_BlurPasses; j++)
                            {
                                unsafeCmd.SetGlobalFloat(m_BlurDirectionX, 0);
                                unsafeCmd.SetGlobalFloat(m_BlurDirectionY, 1);
                                
                                unsafeCmd.SetRenderTarget(passData.BlurBufferB);
                                Blitter.BlitTexture(unsafeCmd, j == 0 ? customData.MaskTexture : blurBufferA, new Vector4(1,1,0,0), m_BlurMaterial, 0);

                                unsafeCmd.SetGlobalFloat(m_BlurDirectionX, 1);
                                unsafeCmd.SetGlobalFloat(m_BlurDirectionY, 0);

                                unsafeCmd.SetRenderTarget(passData.BlurBufferA);
                                Blitter.BlitTexture(unsafeCmd, blurBufferB, new Vector4(1,1,0,0), m_BlurMaterial, 0);
                            }
                        });
                    }

                    using (var builder =
                           renderGraph.AddRasterRenderPass<BlitPassData>("GhostPass_Composite", out var passData))
                    {
                        SetCompositeShaderParameters();
                        passData.BlitMaterial = m_CompositeMat;
                        passData.SourceTexture = resourceData.activeColorTexture;
                        
                        builder.SetInputAttachment(passData.SourceTexture, 0);
                        builder.UseGlobalTexture(m_MemoryRenderTexID);
                        builder.UseGlobalTexture(m_BlurPassRenderTexID);
                        builder.SetRenderAttachment(compositeTempTexture, 0);
                        builder.AllowPassCulling(false);
                        
                        builder.SetRenderFunc((BlitPassData data, RasterGraphContext context) =>
                        {
                            Blitter.BlitTexture(context.cmd, passData.SourceTexture, new Vector4(1,1,0,0), data.BlitMaterial, 0);
                        });
                    }
                    
                    using (var builder =
                           renderGraph.AddRasterRenderPass<BlitPassData>("GhostPass_Copy", out var passData))
                    {
                        passData.SourceTexture = compositeTempTexture;
                        
                        builder.UseTexture(passData.SourceTexture);
                        builder.SetRenderAttachment(resourceData.activeColorTexture, 0);
                        builder.AllowPassCulling(false);
                        
                        builder.SetRenderFunc((BlitPassData data, RasterGraphContext context) =>
                        {
                            Blitter.BlitTexture(context.cmd, passData.SourceTexture, new Vector4(1, 1, 0, 0), 0, true);
                        });
                    }
                }
            }
        }
    }

    [SerializeField] private bool m_IsEnabled = true;
    [SerializeField] private AlbertGhostMemorySettings m_FallbackSettings;
        
    [SerializeField] private AlbertGhostMemoryCompositeSettings m_FallbackCompositeSettings;
    
    /// <summary>
    /// The material used for the ghost effect.
    /// NOTE: the shader is expected to provide the "_PerGhostAlpha" property to set the per object
    /// alpha.
    /// </summary>
    [SerializeField]
    private Material m_GhostMaterial;

    /// <summary>
    /// The material used to blur the ghosts.
    /// </summary>
    [SerializeField]
    private Material m_BlurMaterial;
    private AlbertGhostRenderPass m_AlbertGhostRenderPass;

    public override void Create()
    {
        bool forceFallback = false;
#if UNITY_EDITOR
        //
        // Cannot use Addressables in editor outside of playmode so use fallback
        //
        forceFallback = !EditorApplication.isPlayingOrWillChangePlaymode;
#endif
        var ghostObjectBehaviours = GhostObjectCollection.Instance.GhostObjectBehaviours;
        m_AlbertGhostRenderPass = new AlbertGhostRenderPass(ghostObjectBehaviours, m_GhostMaterial, m_BlurMaterial, m_FallbackCompositeSettings);

        m_AlbertGhostRenderPass.renderPassEvent = RenderPassEvent.AfterRenderingOpaques;
    }

    public override void AddRenderPasses(ScriptableRenderer renderer, ref RenderingData renderingData)
    {
        m_AlbertGhostRenderPass.SetSettings(m_FallbackSettings);
        var render = GhostObjectCollection.Instance.HasSomethingToRender();
            
        if (!render || !m_IsEnabled)
        {
            return;
        }
        renderer.EnqueuePass(m_AlbertGhostRenderPass);
    }
}
