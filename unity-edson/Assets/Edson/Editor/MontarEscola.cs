using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;

namespace Gaviao.Edson.Editor
{
    public static partial class MontarEdson
    {
        private const string EscolaCena = Cenas + "/Escola.unity";
        private const string Escola = Modelos + "/Escola";

        [Serializable]
        private sealed class PortaImportada
        {
            public string nome = "";
            public string titulo = "";
            public bool aberta = false;
            public bool inicio = false;
        }

        [Serializable]
        private sealed class Planta
        {
            public PortaImportada[] portas = Array.Empty<PortaImportada>();
            public string[] luzes = Array.Empty<string>();
        }

        [MenuItem("Gavião/Abrir capítulo na escola")]
        public static void AbrirEscola()
        {
            if (!EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
            if (!File.Exists(EscolaCena)) PrepararEscola();
            EditorSceneManager.OpenScene(EscolaCena);
        }

        public static void PrepararEscola()
        {
            CriarPasta(Cenas);
            CriarPasta(Materiais);
            ConfigurarRenderizacao();
            var cena = NovaCena(new Color(.34f,.30f,.32f));
            GameObject mapa = Instanciar(Escola + "/Escola.fbx");
            PrefabUtility.UnpackPrefabInstance(mapa, PrefabUnpackMode.Completely, InteractionMode.AutomatedAction);
            var indices = mapa.GetComponentsInChildren<Transform>(true)
                .GroupBy(t => t.name).ToDictionary(g => g.Key, g => g.First());
            var planta = JsonUtility.FromJson<Planta>(Ler<TextAsset>(Escola + "/Escola.json").text);
            var tabela = JsonUtility.FromJson<Superficies>(Ler<TextAsset>(Escola + "/Superficies.json").text);
            Dictionary<string, Material> materiais;
            AssetDatabase.StartAssetEditing();
            try { materiais = CarregarSuperficies(tabela.surfaces, Escola, "Escola_"); }
            finally { AssetDatabase.StopAssetEditing(); }
            var slots = tabela.objects.ToDictionary(obj => obj.name, obj => obj.materials);
            AplicarMalhasEscola(mapa, materiais, slots);

            RoteiroEscola.Porta[] portas = planta.portas.Select(dados =>
            {
                string id = dados.nome.Substring("PORTA_".Length);
                return new RoteiroEscola.Porta
                {
                    pivot = indices[dados.nome],
                    folha = indices["FOLHA_" + id],
                    giro = indices["GIRO_" + id],
                    aberta = dados.aberta,
                    titulo = dados.titulo
                };
            }).ToArray();
            int indiceDeposito = Array.FindIndex(planta.portas, porta => porta.inicio);
            RoteiroEscola.Porta portaDeposito = portas[indiceDeposito];
            portaDeposito.folha.name = "COL_Folha";

            AdicionarAlvo(indices["INTERRUPTOR"], new Vector3(.24f,.26f,.24f));
            AdicionarAlvo(indices["CHAVE"], new Vector3(.20f,.16f,.20f), Vector3.up * .065f);
            AdicionarAlvo(indices["CUSCUZ"], new Vector3(.37f,.20f,.37f));
            AdicionarAlvo(indices["MICTORIO"], new Vector3(.5f,.65f,.5f));
            AdicionarAlvo(indices["BOLSA"], new Vector3(.53f,.44f,.41f));
            AdicionarAlvo(indices["PORTAO"], new Vector3(2.3f,2.3f,2.3f), Vector3.up * 1.1f);

            var luzesNoturnas = new List<Light>();
            Light luzDeposito = null;
            foreach (string id in planta.luzes)
            {
                bool deposito = id == "LUZ_DEPOSITO";
                bool cozinha = id.StartsWith("LUZ_COZINHA_", StringComparison.Ordinal);
                Vector3 pos = indices[id].position - Vector3.up * .08f;
                Light lampada = Ponto(deposito ? "Fluorescente do depósito" : id, pos,
                    cozinha || deposito ? new Color(1f,.81f,.61f) : new Color(.97f,.84f,.69f),
                    deposito ? 3.4f : cozinha ? 2.35f : 1.6f, 6.4f);
                if (deposito) luzDeposito = lampada;
                else if (!cozinha) luzesNoturnas.Add(lampada);
            }
            Vector3 ilha = indices["CUSCUZ"].position;
            Luz("Luz quente da bancada", ilha + new Vector3(.6f,1.95f,.45f), ilha,
                new Color(1f,.83f,.57f), 3.4f, 4.5f, 112f);
            Ponto("Lâmpada do banheiro", indices["LUZ_BANHEIRO"].position,
                new Color(1f,.77f,.53f), 2.6f, 6.8f);
            var sol = new GameObject("Sol de fim de tarde", typeof(Light)).GetComponent<Light>();
            sol.type = LightType.Directional;
            sol.intensity = .82f;
            sol.color = new Color(1f,.75f,.61f);
            sol.transform.eulerAngles = new Vector3(26f,-41f,0f);
            sol.shadows = LightShadows.Hard;

            var obj = new GameObject("Miguel — primeira pessoa", typeof(CharacterController), typeof(EdsonAbertura));
            obj.layer = 2;
            Vector3 inicio = indices["INICIO"].position + Vector3.up * .03f;
            Vector3 pertoDaPorta = portaDeposito.pivot.position + (portaDeposito.folha.position - portaDeposito.pivot.position) * .72f;
            Vector3 olhar = Vector3.ProjectOnPlane(pertoDaPorta - inicio, Vector3.up);
            obj.transform.SetPositionAndRotation(inicio, Quaternion.LookRotation(olhar));
            var corpo = obj.GetComponent<CharacterController>();
            corpo.height = 1.76f;
            corpo.center = Vector3.up * .88f;
            corpo.radius = .22f;
            corpo.stepOffset = .27f;
            corpo.skinWidth = .024f;
            Camera camera = CameraEm(inicio + Vector3.up * 1.62f, pertoDaPorta + Vector3.up * 1.45f);
            camera.farClipPlane = 105f;
            camera.backgroundColor = new Color(.47f,.32f,.37f);
            camera.transform.SetParent(obj.transform, true);
            camera.gameObject.AddComponent<AudioListener>();

            var jogador = obj.GetComponent<EdsonAbertura>();
            var roteiro = new GameObject("Roteiro do capítulo", typeof(RoteiroEscola)).GetComponent<RoteiroEscola>();
            GameObject ator = MontarAluno("ProvisorioEdson", "passa_marcha_basecolor.JPEG", out Vector3 frente);
            ator.name = "Passa Marcha — Edson provisório";
            ator.SetActive(false);
            AudioClip trinco = Ler<AudioClip>(Raiz + "/Sons/Trinco.ogg");
            var audio = portaDeposito.pivot.gameObject.AddComponent<AudioSource>();
            audio.clip = trinco;
            audio.playOnAwake = false;
            audio.spatialBlend = 1f;
            jogador.Configurar(camera, luzDeposito, indices["INTERRUPTOR"], indices["CHAVE"], portaDeposito.pivot,
                portaDeposito.giro, audio, Array.Empty<Renderer>(), roteiro);
            roteiro.Configurar(mapa.transform, jogador, ator, frente, portas.Where((_, i) => i != indiceDeposito).ToArray(),
                luzesNoturnas.ToArray(), sol, Ler<AudioClip>(Raiz + "/Sons/Portao.ogg"),
                Ler<AudioClip>(Raiz + "/Sons/Corrente.wav"), trinco, Ler<AudioClip>(Raiz + "/Sons/Muro.ogg"));
            Salvar(cena, EscolaCena);
            EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(EscolaCena, true) };
            AssetDatabase.SaveAssets();
        }

        private static void AplicarMalhasEscola(GameObject mapa, Dictionary<string, Material> materiais,
            Dictionary<string, string[]> slots)
        {
            foreach (MeshFilter filtro in mapa.GetComponentsInChildren<MeshFilter>(true))
            {
                MeshRenderer desenho = filtro.GetComponent<MeshRenderer>();
                if (filtro.name.StartsWith("COL_", StringComparison.Ordinal))
                {
                    Bounds limites = filtro.sharedMesh.bounds;
                    var collider = filtro.gameObject.AddComponent<BoxCollider>();
                    collider.center = limites.center;
                    collider.size = limites.size;
                }
                else if (filtro.name.StartsWith("RAMPA_", StringComparison.Ordinal))
                {
                    var collider = filtro.gameObject.AddComponent<MeshCollider>();
                    collider.sharedMesh = filtro.sharedMesh;
                }
                else
                {
                    if (!slots.TryGetValue(filtro.name, out string[] nomes))
                        throw new InvalidDataException("Material ausente na escola em " + filtro.name);
                    desenho.sharedMaterials = nomes.Select(nome => materiais[nome]).ToArray();
                    continue;
                }
                UnityEngine.Object.DestroyImmediate(desenho);
                UnityEngine.Object.DestroyImmediate(filtro);
            }
        }

        private static void AdicionarAlvo(Transform alvo, Vector3 tamanho, Vector3 centro = default)
        {
            var collider = alvo.gameObject.AddComponent<BoxCollider>();
            // FBX markers can inherit centimetre scale and axis conversion from the root.
            Vector3 x = alvo.InverseTransformVector(Vector3.right * tamanho.x);
            Vector3 y = alvo.InverseTransformVector(Vector3.up * tamanho.y);
            Vector3 z = alvo.InverseTransformVector(Vector3.forward * tamanho.z);
            collider.size = new Vector3(Mathf.Abs(x.x) + Mathf.Abs(y.x) + Mathf.Abs(z.x),
                Mathf.Abs(x.y) + Mathf.Abs(y.y) + Mathf.Abs(z.y),
                Mathf.Abs(x.z) + Mathf.Abs(y.z) + Mathf.Abs(z.z));
            collider.center = alvo.InverseTransformVector(centro);
            collider.isTrigger = true;
        }

        private static Light Ponto(string nome, Vector3 pos, Color cor, float intensidade, float alcance)
        {
            var obj = new GameObject(nome, typeof(Light));
            obj.transform.position = pos;
            Light luz = obj.GetComponent<Light>();
            luz.type = LightType.Point;
            luz.color = cor;
            luz.intensity = intensidade;
            luz.range = alcance;
            return luz;
        }
    }
}
