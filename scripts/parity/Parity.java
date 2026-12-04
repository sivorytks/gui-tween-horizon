// Parity harness: prints every upstream easing curve (float bits) at t = i / 200, i = 0..200.
import com.remarxk.guitween.util.Ease;
import com.remarxk.guitween.util.TweenUtil;

public class Parity {
    public static void main(String[] args) {
        for (Ease e : Ease.values()) {
            StringBuilder sb = new StringBuilder(e.name());
            for (int i = 0; i <= 200; i++) {
                float t = i / 200f;
                sb.append(' ').append(Integer.toHexString(Float.floatToRawIntBits(TweenUtil.applyEase(t, e))));
            }
            System.out.println(sb);
        }
    }
}
