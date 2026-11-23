using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using Gaviao.Edson;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEditor.Animations;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;
using UnityEngine.SceneManagement;

namespace Gaviao.Edson.Editor
{
    public static partial class MontarEdson
    {
        private const string Raiz = "Assets/Edson";
        private const string Modelos = Raiz + "/Modelos";
        private const string Sala = Modelos + "/Deposito";
        private const string Cenas = Raiz + "/Cenas";
        private const string Inicio = Cenas + "/Deposito.unity";
        private const string Revisao = Cenas + "/RevisaoDeRig.unity";
        private const string Materiais = Raiz + "/Materiais";

        [Serializable]
        private sealed class Superficie
        {
            public string name = "";
            public string texture = "";
            public float[] rgba = Array.Empty<float>();
            public float metallic = 0f;
            public float roughness = 0f;
        }

        [Serializable]
        private sealed class MateriaisObjeto
        {
            public string name = "";
            public string[] materials = Array.Empty<string>();
        }

        [Serializable]
        private sealed class Superficies
        {
            public Superficie[] surfaces = Array.Empty<Superficie>();
            public MateriaisObjeto[] objects = Array.Empty<MateriaisObjeto>();
        }

        [MenuItem("Gavião/Montar e abrir a cena Edson")]
        public static void Abrir()
        {
            if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
            Preparar();
            EditorSceneManager.OpenScene(File.Exists(EscolaCena) ? EscolaCena : Inicio);
        }

        [MenuItem("Gavião/Abrir revisão de rig")]
        private static void AbrirRevisao()
        {
            if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
            Preparar();
            EditorSceneManager.OpenScene(Revisao);
        }

        [MenuItem("Gavião/Reproduzir revisão de rig")]
        public static void ReproduzirRevisao()
        {
            if (EditorApplication.isPlayingOrWillChangePlaymode ||
                !EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
            Preparar();
            EditorSceneManager.OpenScene(Revisao);
            EditorApplication.ExecuteMenuItem("Window/General/Game");
            EditorApplication.EnterPlaymode();
        }

        // Also callable with -executeMethod Gaviao.Edson.Editor.MontarEdson.Preparar.
        public static void Preparar()
        {
            if (File.Exists(Inicio) && File.Exists(Revisao)) return;
            CriarPasta(Cenas);
            CriarPasta(Materiais);
            ConfigurarRenderizacao();
            if (!File.Exists(Revisao)) CriarRevisao();
            if (!File.Exists(Inicio)) CriarDeposito();
            EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(Inicio, true) };
            AssetDatabase.SaveAssets();
        }

        private static void ConfigurarRenderizacao()
        {
            const string caminho = Raiz + "/URP Edson.asset";
            UniversalRenderPipelineAsset urp = AssetDatabase.LoadAssetAtPath<UniversalRenderPipelineAsset>(caminho);
            if (urp == null)
            {
                var renderer = ScriptableObject.CreateInstance<UniversalRendererData>();
                AssetDatabase.CreateAsset(renderer, Raiz + "/Renderer Edson.asset");
                ResourceReloader.ReloadAllNullIn(renderer, UniversalRenderPipelineAsset.packagePath);
                EditorUtility.SetDirty(renderer);
                urp = UniversalRenderPipelineAsset.Create(renderer);
                urp.supportsHDR = false;
                urp.msaaSampleCount = 1;
                urp.shadowDistance = 18f;
                urp.maxAdditionalLightsCount = 3;
                var propriedades = new SerializedObject(urp);
                propriedades.FindProperty("m_AdditionalLightShadowsSupported").boolValue = true;
                propriedades.ApplyModifiedPropertiesWithoutUndo();
                AssetDatabase.CreateAsset(urp, caminho);
            }
            GraphicsSettings.defaultRenderPipeline = urp;
            QualitySettings.renderPipeline = null;
            PlayerSettings.colorSpace = ColorSpace.Linear;
        }

        private static void CriarDeposito()
        {
            Scene cena = NovaCena(new Color(.16f, .19f, .26f));
            GameObject sala = Instanciar(Sala + "/Deposito.fbx");
            PrefabUtility.UnpackPrefabInstance(sala, PrefabUnpackMode.Completely, InteractionMode.AutomatedAction);
            var pontos = sala.GetComponentsInChildren<Transform>(true)
                .Where(t => t.name.StartsWith("GAV_", StringComparison.Ordinal))
                .ToDictionary(t => t.name);
            var json = Ler<TextAsset>(Sala + "/Superficies.json");
            var tabela = JsonUtility.FromJson<Superficies>(json.text);
            var superficies = CarregarSuperficies(tabela.surfaces);
            var slotsOriginais = tabela.objects.ToDictionary(obj => obj.name, obj => obj.materials);
            var tubos = new List<Renderer>();

            foreach (MeshFilter filtro in sala.GetComponentsInChildren<MeshFilter>())
            {
                MeshRenderer desenho = filtro.GetComponent<MeshRenderer>();
                if (filtro.name.StartsWith("COL_", StringComparison.Ordinal))
                {
                    Bounds caixa = filtro.sharedMesh.bounds;
                    BoxCollider colisao = filtro.gameObject.AddComponent<BoxCollider>();
                    colisao.center = caixa.center;
                    colisao.size = caixa.size;
                    colisao.isTrigger = filtro.name == "COL_Chave" || filtro.name == "COL_Interruptor";
                    UnityEngine.Object.DestroyImmediate(desenho);
                    UnityEngine.Object.DestroyImmediate(filtro);
                    continue;
                }

                if (!slotsOriginais.TryGetValue(filtro.name, out string[] nomes))
                    throw new InvalidOperationException("Sem dados de material para " + filtro.name);
                Material[] slots = nomes.Select(nome => superficies[nome]).ToArray();

                if (filtro.name.StartsWith("Tubo_fluorescente", StringComparison.Ordinal))
                {
                    var difusor = MaterialPara("Difusor", Color.white, null, 0f, .45f);
                    difusor.EnableKeyword("_EMISSION");
                    difusor.SetColor("_EmissionColor", Color.black);
                    EditorUtility.SetDirty(difusor);
                    slots[0] = difusor;
                    tubos.Add(desenho);
                }
                desenho.sharedMaterials = slots;
                if (!filtro.transform.IsChildOf(pontos["GAV_Porta"]) &&
                    !filtro.transform.IsChildOf(pontos["GAV_Chave"]))
                    GameObjectUtility.SetStaticEditorFlags(filtro.gameObject,
                        StaticEditorFlags.BatchingStatic | StaticEditorFlags.ContributeGI);
            }

            Vector3 lampada = pontos["GAV_LuzSala"].position;
            Light luzSala = Luz("Fluorescente do depósito", lampada, lampada + Vector3.down,
                new Color(1f, .89f, .71f), 3.8f, 6.8f, 132f, true);
            Vector3 direcaoPorta = Vector3.ProjectOnPlane(pontos["GAV_Olhar"].position - lampada,
                Vector3.up).normalized;
            Vector3 rebotePos = lampada - Vector3.up * 1.22f + direcaoPorta * .42f;
            var rebote = new GameObject("Rebate quente do fluorescente", typeof(Light));
            rebote.transform.SetParent(luzSala.transform, false);
            rebote.transform.position = rebotePos;
            var luzRebote = rebote.GetComponent<Light>();
            luzRebote.type = LightType.Point;
            luzRebote.range = 3.6f;
            luzRebote.color = new Color(1f, .81f, .58f);
            luzRebote.intensity = 1.35f;
            luzSala.gameObject.SetActive(false);
            Vector3 hall = pontos["GAV_LuzCorredor"].position;
            Luz("Luminária do corredor", hall, hall + Vector3.down,
                new Color(1f, .73f, .43f), 2.0f, 5.2f, 112f);
            Luz("Reflexo residual", lampada + new Vector3(-.9f, -.22f, .4f), pontos["GAV_Interruptor"].position,
                new Color(.52f, .65f, .89f), .36f, 4.5f, 120f);
            Vector3 janela = pontos["GAV_Janela"].position;
            Luz("Luz fria da janela", janela, pontos["GAV_Olhar"].position,
                new Color(.42f, .62f, 1f), 3.6f, 7.8f, 105f, true);

            var jogador = new GameObject("Miguel — primeira pessoa", typeof(CharacterController), typeof(EdsonAbertura));
            jogador.layer = 2; // Ignore Raycast. The player's own capsule is never a use target.
            Vector3 inicio = pontos["GAV_Inicio"].position;
            Vector3 olhar = pontos["GAV_Olhar"].position - inicio;
            jogador.transform.SetPositionAndRotation(inicio,
                Quaternion.LookRotation(Vector3.ProjectOnPlane(olhar, Vector3.up)));
            CharacterController corpo = jogador.GetComponent<CharacterController>();
            corpo.height = 1.76f;
            corpo.center = Vector3.up * .88f;
            corpo.radius = .22f;
            corpo.stepOffset = .27f;
            corpo.skinWidth = .024f;
            Camera camera = CameraEm(inicio + Vector3.up * 1.62f, pontos["GAV_Olhar"].position);
            camera.transform.SetParent(jogador.transform, true);
            camera.gameObject.AddComponent<AudioListener>();

            AudioSource som = pontos["GAV_Porta"].gameObject.AddComponent<AudioSource>();
            som.clip = Ler<AudioClip>(Raiz + "/Sons/Trinco.ogg");
            som.playOnAwake = false;
            som.spatialBlend = 1f;
            som.minDistance = 1f;
            som.maxDistance = 12f;
            jogador.GetComponent<EdsonAbertura>().Configurar(camera, luzSala, pontos["GAV_Interruptor"],
                pontos["GAV_Chave"], pontos["GAV_Porta"], pontos["GAV_PortaAbre"], som, tubos.ToArray());
            Salvar(cena, Inicio);
        }

        private static void CriarRevisao()
        {
            Scene cena = NovaCena(new Color(.40f, .43f, .49f));
            Vector3 frente = RevisarModelo("Miguel", "miguel_basecolor.JPEG", -.58f);
            RevisarModelo("ProvisorioEdson", "passa_marcha_basecolor.JPEG", .58f);

            GameObject piso = GameObject.CreatePrimitive(PrimitiveType.Cube);
            piso.name = "Piso neutro";
            piso.transform.position = new Vector3(0, -.05f, 0);
            piso.transform.localScale = new Vector3(5, .1f, 4);
            piso.GetComponent<Renderer>().sharedMaterial = MaterialPara("Piso neutro", new Color(.22f, .24f, .27f), null, 0, .85f);

            CameraEm(Vector3.up * 1.07f + frente * 3.7f, new Vector3(0, .92f, 0)).fieldOfView = 38f;
            Luz("Luz de frente", new Vector3(-2, 2.8f, 0) + frente * 2.8f, Vector3.up,
                new Color(1, .92f, .83f), 6f, 12, 70, true);
            Luz("Contraluz", new Vector3(2, 2.4f, 0) - frente * 1.5f, Vector3.up,
                new Color(.50f, .67f, 1), 4f, 9, 66);
            Salvar(cena, Revisao);
        }

        private static Vector3 RevisarModelo(string nome, string textura, float x)
        {
            GameObject aluno = MontarAluno(nome, textura, out Vector3 frente);
            aluno.transform.position = new Vector3(x, 0, 0);
            return frente;
        }

        private static GameObject MontarAluno(string nome, string textura, out Vector3 frente)
        {
            string pasta = Modelos + "/" + nome;
            GameObject aluno = Instanciar(pasta + "/" + nome + ".fbx");
            var pele = MaterialPara(nome, Color.white, Ler<Texture2D>(pasta + "/" + nome + ".fbm/" + textura), 0f, .84f);
            var malha = aluno.GetComponentInChildren<SkinnedMeshRenderer>();
            if (malha == null) throw new InvalidOperationException(nome + " foi importado sem esqueleto.");
            malha.sharedMaterial = pele;

            Transform[] ossos = aluno.GetComponentsInChildren<Transform>();
            Transform Osso(string osso) => ossos.First(t => t.name == osso ||
                t.name == "mixamorig:" + osso || t.name == "mixamorig_" + osso);
            string arquivo = pasta + "/" + nome + ".fbx";
            AnimationClip caminhada = AssetDatabase.LoadAllAssetsAtPath(arquivo)
                .OfType<AnimationClip>().FirstOrDefault(clip => !clip.name.StartsWith("__preview__", StringComparison.Ordinal));
            if (caminhada == null)
                aluno.AddComponent<RespiracaoRevisao>().Configurar(Osso("Spine2"), Osso("Neck"));
            else
            {
                Animator animator = aluno.GetComponent<Animator>();
                if (animator == null) animator = aluno.AddComponent<Animator>();
                const string controlador = Raiz + "/Caminhada Edson.controller";
                var controller = AssetDatabase.LoadAssetAtPath<AnimatorController>(controlador);
                if (controller == null)
                    controller = AnimatorController.CreateAnimatorControllerAtPathWithClip(controlador, caminhada);
                animator.runtimeAnimatorController = controller;
                animator.applyRootMotion = false;
            }
            frente = Vector3.ProjectOnPlane(Osso("LeftToeBase").position - Osso("LeftFoot").position,
                Vector3.up).normalized;
            return aluno;
        }

        private static Dictionary<string, Material> CarregarSuperficies(Superficie[] dados, string pasta = Sala, string prefixo = "")
        {
            return dados.ToDictionary(d => d.name, d =>
            {
                Texture2D textura = string.IsNullOrEmpty(d.texture) ? null : Ler<Texture2D>(pasta + "/" + d.texture);
                Color cor = new Color(d.rgba[0], d.rgba[1], d.rgba[2], d.rgba[3]).gamma;
                Material material = MaterialPara(prefixo + d.name, cor, textura, d.metallic, d.roughness, atualizar: prefixo.Length != 0);
                bool transparente = cor.a < .99f;
                if ((material.GetFloat("_Surface") != 0f) != transparente)
                {
                    material.SetFloat("_Surface", transparente ? 1f : 0f);
                    material.SetFloat("_SrcBlend", (float)(transparente ? BlendMode.SrcAlpha : BlendMode.One));
                    material.SetFloat("_DstBlend", (float)(transparente ? BlendMode.OneMinusSrcAlpha : BlendMode.Zero));
                    material.SetFloat("_ZWrite", transparente ? 0f : 1f);
                    if (transparente) material.EnableKeyword("_SURFACE_TYPE_TRANSPARENT");
                    else material.DisableKeyword("_SURFACE_TYPE_TRANSPARENT");
                    material.SetOverrideTag("RenderType", transparente ? "Transparent" : "Opaque");
                    material.renderQueue = (int)(transparente ? RenderQueue.Transparent : RenderQueue.Geometry);
                    EditorUtility.SetDirty(material);
                }
                return material;
            });
        }

        private static Material MaterialPara(string nome, Color cor, Texture2D textura, float metal, float rugosidade, bool atualizar = false)
        {
            string caminho = Materiais + "/" + nome + ".mat";
            Material material = AssetDatabase.LoadAssetAtPath<Material>(caminho);
            bool novo = material == null;
            if (!novo && !atualizar) return material;
            if (novo)
            {
                Shader shader = Shader.Find("Universal Render Pipeline/Lit");
                if (shader == null) throw new InvalidOperationException("Shader Lit do URP indisponível.");
                material = new Material(shader);
            }
            material.SetColor("_BaseColor", cor);
            material.SetTexture("_BaseMap", textura);
            material.SetFloat("_Metallic", metal);
            material.SetFloat("_Smoothness", 1f - rugosidade);
            if (novo) AssetDatabase.CreateAsset(material, caminho);
            else EditorUtility.SetDirty(material);
            return material;
        }

        private static Scene NovaCena(Color ambiente)
        {
            Scene cena = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            RenderSettings.ambientMode = AmbientMode.Flat;
            RenderSettings.ambientLight = ambiente;
            RenderSettings.reflectionIntensity = .22f;
            return cena;
        }

        private static Camera CameraEm(Vector3 pos, Vector3 alvo)
        {
            GameObject obj = new GameObject("Câmera", typeof(Camera));
            obj.tag = "MainCamera";
            obj.transform.SetPositionAndRotation(pos, Quaternion.LookRotation(alvo - pos));
            Camera camera = obj.GetComponent<Camera>();
            camera.clearFlags = CameraClearFlags.SolidColor;
            camera.backgroundColor = new Color(.084f, .14f, .23f);
            camera.nearClipPlane = .04f;
            camera.farClipPlane = 45f;
            camera.fieldOfView = 64f;
            return camera;
        }

        private static Light Luz(string nome, Vector3 pos, Vector3 alvo, Color cor, float intensidade,
            float alcance, float abertura, bool sombras = false)
        {
            var obj = new GameObject(nome, typeof(Light));
            obj.transform.SetPositionAndRotation(pos, Quaternion.LookRotation(alvo - pos,
                Mathf.Abs(Vector3.Dot((alvo - pos).normalized, Vector3.up)) > .99f ? Vector3.forward : Vector3.up));
            Light luz = obj.GetComponent<Light>();
            luz.type = LightType.Spot;
            luz.intensity = intensidade;
            luz.color = cor;
            luz.range = alcance;
            luz.spotAngle = abertura;
            luz.innerSpotAngle = abertura * .60f;
            luz.shadows = sombras ? LightShadows.Hard : LightShadows.None;
            return luz;
        }

        private static T Ler<T>(string caminho) where T : UnityEngine.Object =>
            AssetDatabase.LoadAssetAtPath<T>(caminho) ?? throw new FileNotFoundException("Asset ausente", caminho);

        private static GameObject Instanciar(string caminho) =>
            (GameObject)PrefabUtility.InstantiatePrefab(Ler<GameObject>(caminho));

        private static void CriarPasta(string caminho)
        {
            if (!AssetDatabase.IsValidFolder(caminho))
                AssetDatabase.CreateFolder(Path.GetDirectoryName(caminho), Path.GetFileName(caminho));
        }

        private static void Salvar(Scene cena, string caminho)
        {
            if (!EditorSceneManager.SaveScene(cena, caminho))
                throw new IOException("Falha ao salvar " + caminho);
        }
    }

    internal sealed class ImportarModelosEdson : AssetPostprocessor
    {
        private void OnPreprocessModel()
        {
            if (!assetPath.StartsWith("Assets/Edson/Modelos/", StringComparison.Ordinal)) return;
            var modelo = (ModelImporter)assetImporter;
            modelo.preserveHierarchy = true;
            modelo.optimizeGameObjects = false;
            modelo.importCameras = false;
            modelo.importLights = false;
            bool deposito = assetPath.EndsWith("/Deposito.fbx", StringComparison.Ordinal);
            bool cenario = deposito || assetPath.EndsWith("/Escola.fbx", StringComparison.Ordinal);
            modelo.animationType = cenario ? ModelImporterAnimationType.None : ModelImporterAnimationType.Generic;
            modelo.importAnimation = assetPath.EndsWith("/ProvisorioEdson.fbx", StringComparison.Ordinal);
            modelo.skinWeights = ModelImporterSkinWeights.Standard;
            modelo.materialImportMode = ModelImporterMaterialImportMode.ImportStandard;
            modelo.generateSecondaryUV = deposito;
            if (deposito)
            {
                modelo.secondaryUVMarginMethod = ModelImporterSecondaryUVMarginMethod.Manual;
                modelo.secondaryUVPackMargin = 2f;
            }
        }

        private void OnPreprocessAnimation()
        {
            if (!assetPath.EndsWith("/Modelos/ProvisorioEdson/ProvisorioEdson.fbx", StringComparison.Ordinal)) return;
            var modelo = (ModelImporter)assetImporter;
            ModelImporterClipAnimation[] clipes = modelo.defaultClipAnimations;
            foreach (var clipe in clipes) clipe.loopTime = true;
            modelo.clipAnimations = clipes;
        }
    }
}
