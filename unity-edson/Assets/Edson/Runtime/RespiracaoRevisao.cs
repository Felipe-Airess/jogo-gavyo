using UnityEngine;

namespace Gaviao.Edson
{
    public sealed class RespiracaoRevisao : MonoBehaviour
    {
        [SerializeField] private Transform peito;
        [SerializeField] private Transform pescoco;
        private Quaternion peitoRepouso;
        private Quaternion pescocoRepouso;
        private Vector3 eixoPeito;
        private Vector3 eixoPescoco;

        public void Configurar(Transform torax, Transform cervical)
        {
            peito = torax;
            pescoco = cervical;
        }

        private void Awake()
        {
            peitoRepouso = peito.localRotation;
            pescocoRepouso = pescoco.localRotation;
            eixoPeito = peito.InverseTransformDirection(transform.right);
            eixoPescoco = pescoco.InverseTransformDirection(transform.right);
        }

        private void LateUpdate()
        {
            float ciclo = Mathf.Sin(Time.time * (2f * Mathf.PI / 4.1f));
            peito.localRotation = peitoRepouso * Quaternion.AngleAxis(.65f * ciclo, eixoPeito);
            pescoco.localRotation = pescocoRepouso * Quaternion.AngleAxis(-.52f * ciclo, eixoPescoco);
        }
    }
}
