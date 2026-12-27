// Lit la fenêtre de Studio, reconnaît le code-barres de la caméra de tournage et garde une seule image par numéro.
// Compiler : csc /nologo /optimize+ /platform:x64 /r:System.Drawing.dll Capteur.cs
// Lancer   : Capteur.exe <dossier de sortie> [secondes sans code avant l'arrêt, 90 par défaut]
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading;

static class Capteur
{
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
    [DllImport("kernel32.dll")] static extern uint SetThreadExecutionState(uint f);
    struct RECT { public int G, H, D, B; }
    const int N = 22;

    class Image1 { public Bitmap B; public byte[] Px; public int L, H, Pas; }
    static Rectangle vue = Rectangle.Empty;

    static bool Proche(byte[] p, int i, int r, int g, int b)
    {
        return Math.Abs(p[i + 2] - r) < 50 && Math.Abs(p[i + 1] - g) < 50 && Math.Abs(p[i] - b) < 50;
    }

    // cherche la colonne rose (haut) et verte (bas), puis le trait cyan à droite
    static bool Trouver(Image1 m)
    {
        for (int x = 2; x < m.L / 2; x += 6)
            for (int y = 2; y < m.H / 2; y += 10)
            {
                int i = y * m.Pas + x * 4;
                if (!Proche(m.Px, i, 255, 0, 255)) continue;
                int haut = y, gauche = x, bas = -1, droite = -1;
                while (haut > 0 && Proche(m.Px, (haut - 1) * m.Pas + x * 4, 255, 0, 255)) haut--;
                while (gauche > 0 && Proche(m.Px, y * m.Pas + (gauche - 1) * 4, 255, 0, 255)) gauche--;
                for (int v = m.H - 1; v > haut + 100; v--)
                    if (Proche(m.Px, v * m.Pas + (gauche + 4) * 4, 0, 255, 0)) { bas = v; break; }
                if (bas < 0) continue;
                for (int u = m.L - 1; u > gauche + 200; u--)
                    if (Proche(m.Px, ((haut + bas) / 2) * m.Pas + u * 4, 0, 255, 255)) { droite = u; break; }
                if (droite < 0) continue;
                vue = Rectangle.FromLTRB(gauche, haut, droite + 1, bas + 1);
                return true;
            }
        return false;
    }

    // -1 : pas de code ; sinon scène * 4096 + image
    static int Lire(Image1 m)
    {
        if (vue.IsEmpty || vue.Bottom > m.H || vue.Right > m.L) return -1;
        int x = vue.Left + 10, valeur = 0, pair = 0;
        for (int n = 0; n < N; n++)
        {
            int y = vue.Top + (int)((n + 0.5) * vue.Height / N), i = y * m.Pas + x * 4;
            if (n == 0) { if (!Proche(m.Px, i, 255, 0, 255)) return -1; continue; }
            if (n == N - 1) { if (!Proche(m.Px, i, 0, 255, 0)) return -1; continue; }
            int bit = m.Px[i + 1] > 128 ? 1 : 0;
            if (n == N - 2) { if (bit != pair) return -1; continue; }
            pair ^= bit;
            int rang = n - 1;
            if (rang < 7) valeur |= bit << (12 + rang); else valeur |= bit << (rang - 7);
        }
        return valeur;
    }

    static BlockingCollection<KeyValuePair<string, Image1>> aEcrire = new BlockingCollection<KeyValuePair<string, Image1>>(6);
    static ConcurrentBag<Image1> libres = new ConcurrentBag<Image1>();
    static void Ecrire()
    {
        var codec = ImageCodecInfo.GetImageEncoders().First(c => c.MimeType == "image/jpeg");
        var q = new EncoderParameters(1);
        q.Param[0] = new EncoderParameter(System.Drawing.Imaging.Encoder.Quality, 95L);
        foreach (var x in aEcrire.GetConsumingEnumerable())
        {
            // la bande du milieu en 16:9 : une fois redressée, c'est une vidéo verticale entière
            int h = vue.Height & ~1, l = Math.Min((int)(h * 16.0 / 9.0), vue.Width) & ~1;
            var bout = new Rectangle(vue.Left + (vue.Width - l) / 2, vue.Top, l, h);
            using (var b = x.Value.B.Clone(bout, PixelFormat.Format24bppRgb)) b.Save(x.Key, codec, q);
            libres.Add(x.Value);
        }
    }

    static int Main(string[] a)
    {
        SetProcessDPIAware();
        SetThreadExecutionState(0x80000003); // l'écran reste allumé pendant le tournage
        string sortie = a[0];
        int patience = a.Length > 1 ? int.Parse(a[1]) : 90;
        Directory.CreateDirectory(sortie);
        var studio = Process.GetProcessesByName("RobloxStudioBeta").FirstOrDefault(p => p.MainWindowHandle != IntPtr.Zero);
        if (studio == null) { Console.WriteLine("Studio introuvable"); return 1; }
        IntPtr f = studio.MainWindowHandle;
        var fils = new List<Thread>();
        for (int i = 0; i < 3; i++) { var t = new Thread(Ecrire); t.Start(); fils.Add(t); }

        Image1 avant = null;
        int codeAvant = -1, vus = 0, tours = 0, dernierScene = -1, dernierImage = 0;
        var bilan = new SortedDictionary<int, int[]>(); // scène -> images, trous, vues
        var chrono = Stopwatch.StartNew();
        double dernier = 0;
        while (chrono.Elapsed.TotalSeconds - dernier < patience && !File.Exists(Path.Combine(sortie, "stop")))
        {
            if (IsIconic(f)) { Thread.Sleep(200); continue; }
            RECT r; GetWindowRect(f, out r);
            int L = r.D - r.G, H = r.B - r.H;
            Image1 m;
            if (!libres.TryTake(out m) || m.L != L || m.H != H)
                m = new Image1 { B = new Bitmap(L, H, PixelFormat.Format32bppRgb), L = L, H = H };
            using (var g = Graphics.FromImage(m.B)) { IntPtr dc = g.GetHdc(); PrintWindow(f, dc, 2); g.ReleaseHdc(dc); }
            var d = m.B.LockBits(new Rectangle(0, 0, L, H), ImageLockMode.ReadOnly, PixelFormat.Format32bppRgb);
            m.Pas = d.Stride;
            if (m.Px == null || m.Px.Length != d.Stride * H) m.Px = new byte[d.Stride * H];
            Marshal.Copy(d.Scan0, m.Px, 0, m.Px.Length);
            m.B.UnlockBits(d);
            tours++;
            int code = Lire(m);
            if (code < 0 && Trouver(m)) code = Lire(m);
            if (code >= 0) dernier = chrono.Elapsed.TotalSeconds;
            if (code != codeAvant)
            {
                if (codeAvant > 0 && (codeAvant & 4095) > 0)
                {
                    int s = codeAvant >> 12, n = codeAvant & 4095;
                    if (!bilan.ContainsKey(s)) { bilan[s] = new int[3]; Directory.CreateDirectory(Path.Combine(sortie, s.ToString("00"))); }
                    if (s == dernierScene && n > dernierImage + 1) bilan[s][1] += n - dernierImage - 1;
                    dernierScene = s; dernierImage = n;
                    bilan[s][0]++; bilan[s][2] += vus;
                    aEcrire.Add(new KeyValuePair<string, Image1>(Path.Combine(sortie, s.ToString("00"), n.ToString("0000") + ".jpg"), avant));
                    avant = null;
                    if (n % 60 == 0) Console.WriteLine("scene {0} image {1}, {2:0.0} lectures/s", s, n, tours / chrono.Elapsed.TotalSeconds);
                }
                vus = 0;
            }
            if (avant != null) libres.Add(avant);
            avant = m; codeAvant = code; vus++;
        }
        aEcrire.CompleteAdding();
        foreach (var t in fils) t.Join();
        using (var w = new StreamWriter(Path.Combine(sortie, "bilan.txt")))
        {
            w.WriteLine("vue " + vue + ", " + (tours / chrono.Elapsed.TotalSeconds).ToString("0.0") + " lectures/s");
            foreach (var b in bilan) w.WriteLine("scene {0} : {1} images, {2} manquantes, vues {3:0.0} fois", b.Key, b.Value[0], b.Value[1], (double)b.Value[2] / b.Value[0]);
        }
        Console.Write(File.ReadAllText(Path.Combine(sortie, "bilan.txt")));
        return 0;
    }
}
