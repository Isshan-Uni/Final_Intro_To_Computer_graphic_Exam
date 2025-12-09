using UnityEngine;

public class ToggelOnandOff : MonoBehaviour
{
    public GameObject Fireball;
    bool ison;

    private void Update()
    {
        if (Input.GetKeyDown(KeyCode.E))
        {
            Fireball.SetActive(ison);
            ison = !ison;
        }
    }
}
