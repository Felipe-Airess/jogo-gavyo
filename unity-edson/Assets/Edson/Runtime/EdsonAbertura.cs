using System.Collections;
using UnityEngine;

namespace Gaviao.Edson
{
    [RequireComponent(typeof(CharacterController))]
    public sealed class EdsonAbertura : MonoBehaviour
    {
        [SerializeField] private Camera olhos;
        [SerializeField] private Light luzDeposito;
        [SerializeField] private Transform interruptor;
        [SerializeField] private Transform chave;
        [SerializeField] private Transform porta;
        [SerializeField] private Transform destinoPorta;
        [SerializeField] private AudioSource somTrinco;

        [SerializeField] private RoteiroEscola roteiro;

        public Camera Olhos => olhos;
        public bool Agachado => corpo.height < 1.3f;
        public float Velocidade => Vector3.ProjectOnPlane(corpo.velocity, Vector3.up).magnitude;
        public bool Travado { get; set; }

        private CharacterController corpo;
        private float pitch;
        private float queda;
        private int mascaraInteracao;
        private bool temChave;
        private bool portaAberta;
        private BoxCollider colisorPorta;
        private Quaternion portaFechada;
        private Quaternion portaAbertaRotacao;
        [SerializeField] private Renderer[] tubos;
        private MaterialPropertyBlock brilho;
        private GUIStyle legenda;
        private string pensamento;
        private float pensamentoAte;

        public void Configurar(Camera camera, Light lampada, Transform placa, Transform item,
            Transform folha, Transform abertura, AudioSource som, Renderer[] difusores, RoteiroEscola escola = null)
        {
            olhos = camera;
            luzDeposito = lampada;
            interruptor = placa;
            chave = item;
            porta = folha;
            destinoPorta = abertura;
            somTrinco = som;
            tubos = difusores;
            roteiro = escola;
        }

        private void Start()
        {
            corpo = GetComponent<CharacterController>();
            pitch = Mathf.DeltaAngle(0f, olhos.transform.localEulerAngles.x);
            portaFechada = porta.rotation;
            colisorPorta = porta.GetComponentInChildren<BoxCollider>();
            Vector3 folha = porta.Find("COL_Folha").position - porta.position;
            Vector3 destino = destinoPorta.position - porta.position;
            float giro = Vector3.SignedAngle(folha, destino, Vector3.up);
            portaAbertaRotacao = Quaternion.AngleAxis(roteiro == null ? Mathf.Sign(giro) * 95f : giro, Vector3.up) * portaFechada;
            mascaraInteracao = ~(1 << gameObject.layer);
            brilho = new MaterialPropertyBlock();
            DefinirLuz(false);
            Pensar(roteiro != null ? "Acordei tarde. Minha bolsa está lá em cima. Antes, vou até a cozinha."
                : "Acordei tarde. Minha bolsa está lá em cima.", 5f);
            TravarMouse(true);
        }

        private void Update()
        {
            Quaternion destino = portaAberta ? portaAbertaRotacao : portaFechada;
            porta.rotation = Quaternion.RotateTowards(porta.rotation, destino, 140f * Time.deltaTime);
            if (!portaAberta && colisorPorta != null && colisorPorta.isTrigger &&
                Quaternion.Angle(porta.rotation, destino) < .15f)
                colisorPorta.isTrigger = false;
            if (Input.GetKeyDown(KeyCode.Escape))
                TravarMouse(false);
            if (Cursor.lockState != CursorLockMode.Locked)
            {
                if (Input.GetMouseButtonDown(0))
                    TravarMouse(true);
                return;
            }

            if (Travado) return;
            transform.Rotate(0f, Input.GetAxisRaw("Mouse X") * 2.1f, 0f);
            pitch = Mathf.Clamp(pitch - Input.GetAxisRaw("Mouse Y") * 2.1f, -83f, 83f);
            olhos.transform.localRotation = Quaternion.Euler(pitch, 0f, 0f);

            bool agachado = Input.GetKey(KeyCode.LeftControl) || Input.GetKey(KeyCode.C);
            float altura = agachado ? 1.08f : 1.76f;
            if (altura <= corpo.height ||
                !Physics.Raycast(transform.position + Vector3.up * corpo.height, Vector3.up,
                    altura - corpo.height + .03f, mascaraInteracao, QueryTriggerInteraction.Ignore))
            {
                corpo.height = altura;
                corpo.center = Vector3.up * altura / 2f;
            }
            float alturaOlho = Mathf.Min(agachado ? .97f : 1.62f, corpo.height - .1f);
            Vector3 posOlho = olhos.transform.localPosition;
            posOlho.y = Mathf.MoveTowards(posOlho.y, alturaOlho, 4f * Time.deltaTime);
            olhos.transform.localPosition = posOlho;

            Vector2 teclas = new Vector2(Input.GetAxisRaw("Horizontal"), Input.GetAxisRaw("Vertical"));
            teclas = Vector2.ClampMagnitude(teclas, 1f);
            float velocidade = agachado ? 1.1f : Input.GetKey(KeyCode.LeftShift) ? 3.6f : 1.9f;
            Vector3 direcao = transform.right * teclas.x + transform.forward * teclas.y;
            queda = corpo.isGrounded ? -2f : queda - 10f * Time.deltaTime;
            corpo.Move((direcao * velocidade + Vector3.up * queda) * Time.deltaTime);

            if (Input.GetKeyDown(KeyCode.E))
                Interagir(Alvo());
        }

        private Transform Alvo()
        {
            Ray raio = new Ray(olhos.transform.position, olhos.transform.forward);
            if (!Physics.Raycast(raio, out RaycastHit hit, 2.2f, mascaraInteracao, QueryTriggerInteraction.Collide))
                return null;
            Transform atingido = hit.collider.transform;
            if (atingido.IsChildOf(interruptor)) return interruptor;
            if (!temChave && atingido.IsChildOf(chave)) return chave;
            if (atingido.IsChildOf(porta)) return porta;
            return roteiro != null ? roteiro.Alvo(atingido) : null;
        }

        private void Interagir(Transform alvo)
        {
            if (alvo == interruptor)
            {
                StopAllCoroutines();
                if (luzDeposito.gameObject.activeSelf) DefinirLuz(false);
                else StartCoroutine(Acender());
            }
            else if (alvo == chave)
            {
                temChave = true;
                chave.gameObject.SetActive(false);
                Pensar("Achei a chave.", 2.5f);
            }
            else if (alvo == porta)
            {
                if (!temChave)
                {
                    Pensar("Trancada. Será que a chave caiu perto do banco?", 4f);
                    return;
                }
                portaAberta = !portaAberta;
                if (colisorPorta != null) colisorPorta.isTrigger = true;
                if (somTrinco.clip != null) somTrinco.Play();
            }
            else if (roteiro != null && alvo != null)
                roteiro.Interagir(alvo);
        }

        private IEnumerator Acender()
        {
            DefinirLuz(true);
            yield return new WaitForSeconds(.08f);
            DefinirLuz(false);
            yield return new WaitForSeconds(.07f);
            DefinirLuz(true);
        }

        private void DefinirLuz(bool acesa)
        {
            luzDeposito.gameObject.SetActive(acesa);
            brilho.SetColor("_EmissionColor", acesa ? new Color(.85f, .73f, .53f) : Color.black);
            foreach (Renderer tubo in tubos)
                tubo.SetPropertyBlock(brilho);
        }

        public void Reposicionar(Vector3 destino, Vector3 frente)
        {
            corpo.enabled = false;
            transform.SetPositionAndRotation(destino, Quaternion.LookRotation(frente, Vector3.up));
            olhos.transform.localRotation = Quaternion.identity;
            pitch = 0f;
            queda = 0f;
            corpo.enabled = true;
        }

        public void Pensar(string mensagem, float segundos)
        {
            pensamento = mensagem;
            pensamentoAte = Time.time + segundos;
        }

        private static void TravarMouse(bool prender)
        {
            Cursor.lockState = prender ? CursorLockMode.Locked : CursorLockMode.None;
            Cursor.visible = !prender;
        }

        private void OnDisable() => TravarMouse(false);

        private void OnGUI()
        {
            if (Event.current.type != EventType.Repaint) return;
            if (legenda == null)
            {
                legenda = new GUIStyle(GUI.skin.label) { alignment = TextAnchor.MiddleCenter, wordWrap = true };
                legenda.normal.textColor = new Color(.92f, .89f, .81f);
            }
            legenda.fontSize = Mathf.Clamp(Screen.height / 40, 14, 22);
            float centro = Screen.height / 2f;
            if (Cursor.lockState != CursorLockMode.Locked)
            {
                GUI.Label(new Rect(0, centro - 20, Screen.width, 40), "Clique para voltar", legenda);
                return;
            }
            GUI.Label(new Rect(0, centro - 15, Screen.width, 30), "·", legenda);
            Transform alvo = Alvo();
            string acao = alvo == interruptor ? (luzDeposito.gameObject.activeSelf ? "Apagar a luz" : "Acender a luz")
                : alvo == chave ? "Pegar a chave" : alvo == porta ? (portaAberta ? "Fechar a porta" : "Abrir a porta")
                : roteiro != null ? roteiro.Dica(alvo) : "";
            if (acao.Length > 0)
                GUI.Label(new Rect(0, centro + 14, Screen.width, 35), "E   " + acao, legenda);
            if (Time.time < pensamentoAte)
                GUI.Label(new Rect(Screen.width * .15f, Screen.height - 80, Screen.width * .70f, 55), pensamento, legenda);
        }
    }
}
