// Installeur Windows de PokeFly 2.0 : un seul .exe, sans internet. L'archive de l'addon est dans les ressources.
// Deux choix : installer dans Interface\AddOns\PokeFly2, ou extraire le dossier PokeFly2 sur le Bureau.
// Essais sans fenetre : Installeur.exe /dossier "<..._forever_>"   ou   Installeur.exe /extraire "<dossier>"
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Reflection;
using System.Security.Cryptography;
using System.Threading;
using System.Windows.Forms;
[assembly: AssemblyTitle("Installer PokeFly 2.0")]
[assembly: AssemblyVersion("2.0.0.0")]

static class Installeur {
  [STAThread] static int Main(string[] a) {
    if (a.Length == 2 && (a[0] == "/dossier" || a[0] == "/extraire")) {
      try { if (a[0] == "/dossier") Installer(a[1], null); else Deballer(DossierLibre(a[1]), null); return 0; }
      catch (Exception e) { File.WriteAllText(Path.Combine(Path.GetTempPath(), "PokeFly2-installeur.log"), e.ToString()); return 1; }
    }
    Application.EnableVisualStyles();
    Application.Run(new Fenetre());
    return 0;
  }

  public static string Trouver() {
    string[] lieux = { "World of Warcraft", @"Program Files (x86)\World of Warcraft", @"Program Files\World of Warcraft", @"Games\World of Warcraft", @"Jeux\World of Warcraft", @"Blizzard\World of Warcraft" };
    foreach (DriveInfo d in DriveInfo.GetDrives()) {
      if (!d.IsReady) continue;
      foreach (string l in lieux) { string p = Path.Combine(d.RootDirectory.FullName, l, "_forever_"); if (Directory.Exists(p)) return p; }
    }
    return "";
  }

  public static string Corriger(string p) {
    p = p.Trim().TrimEnd('\\', '/');
    if (p.Length > 0 && !Nom(p).Equals("_forever_", StringComparison.OrdinalIgnoreCase) && Directory.Exists(Path.Combine(p, "_forever_"))) p = Path.Combine(p, "_forever_");
    return p;
  }
  static string Nom(string p) { return Path.GetFileName(p); }

  // Version legere (Discord, 10 Mo par fichier) : l'archive est dans des fichiers PokeFly2-partieXX.bin
  const int PARTIES = 11;
  const string EMPREINTE = "00f0451aa8e67315d1d4f75d13ee3dfd24d895c9dd4084a730eaa3d3ce23e63b";
  static void Rassembler(Stream o) {
    string ici = AppDomain.CurrentDomain.BaseDirectory;
    string[] lieux = { ici, Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), "Downloads") };
    List<string> manque = new List<string>();
    for (int i = 1; i <= PARTIES; i++) {
      string nom = "PokeFly2-partie" + i.ToString("00") + ".bin", p = null;
      foreach (string l in lieux) if (p == null && File.Exists(Path.Combine(l, nom))) p = Path.Combine(l, nom);
      if (p == null) manque.Add(i.ToString()); else using (FileStream f = File.OpenRead(p)) f.CopyTo(o);
    }
    if (manque.Count > 0) throw new Exception("Mets les " + PARTIES + " parties dans le même dossier que l'installeur. Il manque : " + string.Join(", ", manque.ToArray()) + ".");
  }
  static string Empreinte(string f) {
    using (SHA256 h = SHA256.Create()) using (FileStream s = File.OpenRead(f)) return BitConverter.ToString(h.ComputeHash(s)).Replace("-", "").ToLowerInvariant();
  }

  public static int Installer(string cible, Action<string> dire) {
    Action<string> D = dire ?? delegate { };
    cible = Corriger(cible);
    if (!Directory.Exists(cible) || !Nom(cible).Equals("_forever_", StringComparison.OrdinalIgnoreCase))
      throw new Exception("Choisis le dossier _forever_ de World of Warcraft.");
    return Deballer(Path.Combine(cible, "Interface", "AddOns", "PokeFly2"), D);
  }

  // Le dossier doit s'appeler PokeFly2 pour marcher dans WoW. S'il existe deja, rien n'est ecrase.
  public static string DossierLibre(string parent) {
    string d = Path.Combine(parent, "PokeFly2");
    for (int i = 1; Directory.Exists(d); i++) d = Path.Combine(parent, "PokeFly2-extrait" + (i > 1 ? "-" + i : ""), "PokeFly2");
    return d;
  }

  public static int Deballer(string dest, Action<string> dire) {
    Action<string> D = dire ?? delegate { };
    string tmp = Path.Combine(Path.GetTempPath(), "PokeFly2-install-" + Guid.NewGuid().ToString("N"));
    Directory.CreateDirectory(tmp);
    try {
      D("Préparation...");
      string arc = Path.Combine(tmp, "pf2.tar.bz2");
      using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream("pf2"))
      using (FileStream o = File.Create(arc)) { if (s != null) s.CopyTo(o); else Rassembler(o); }
      if (Empreinte(arc) != EMPREINTE) throw new Exception("Une partie est abîmée ou incomplète : retélécharge-les.");
      D("Extraction (environ 30 secondes)...");
      ProcessStartInfo i = new ProcessStartInfo(Path.Combine(Environment.SystemDirectory, "tar.exe"), "-xf pf2.tar.bz2");
      i.WorkingDirectory = tmp; i.UseShellExecute = false; i.CreateNoWindow = true;
      using (Process p = Process.Start(i)) { p.WaitForExit(); if (p.ExitCode != 0) throw new Exception("L'extraction a échoué. Windows 10 (2018) ou plus récent est nécessaire."); }
      DirectoryInfo src = new DirectoryInfo(Path.Combine(tmp, "PokeFly2"));
      FileInfo[] tous = src.GetFiles("*", SearchOption.AllDirectories);
      int n = 0;
      foreach (FileInfo f in tous) {
        string c = Path.Combine(dest, f.FullName.Substring(src.FullName.Length + 1));
        Directory.CreateDirectory(Path.GetDirectoryName(c));
        f.CopyTo(c, true);
        if (new FileInfo(c).Length != f.Length) throw new Exception("Fichier mal copié : " + c);
        if (++n % 25 == 0) D("Copie : " + n + " / " + tous.Length);
      }
      return n;
    } finally { try { Directory.Delete(tmp, true); } catch { } }
  }
}

class Fenetre : Form {
  TextBox chemin = new TextBox(); Label etat = new Label(); Button go = new Button(), bureau = new Button(), autre = new Button(); ProgressBar barre = new ProgressBar();
  public Fenetre() {
    Text = "Installer PokeFly 2.0"; ClientSize = new Size(560, 250); FormBorderStyle = FormBorderStyle.FixedDialog; MaximizeBox = false;
    StartPosition = FormStartPosition.CenterScreen; Font = new Font("Segoe UI", 10F); BackColor = Color.FromArgb(16, 22, 38); ForeColor = Color.White;
    Label t = new Label(); t.Text = "PokeFly 2.0"; t.Font = new Font("Segoe UI", 20F, FontStyle.Bold); t.ForeColor = Color.FromArgb(255, 220, 90); t.SetBounds(20, 12, 520, 40);
    Label l = new Label(); l.Text = "Dossier _forever_ de World of Warcraft :"; l.SetBounds(22, 62, 500, 22);
    chemin.SetBounds(22, 88, 400, 26); chemin.Text = Installeur.Trouver();
    Style(autre, "Parcourir...", Color.FromArgb(52, 70, 110)); autre.SetBounds(432, 86, 106, 30);
    etat.SetBounds(22, 126, 516, 44); etat.Text = chemin.Text == "" ? "WoW n'a pas été trouvé : clique sur Parcourir." : "Prêt à installer.";
    barre.SetBounds(22, 174, 516, 8); barre.Style = ProgressBarStyle.Marquee; barre.Visible = false;
    Style(go, "Installer", Color.FromArgb(36, 132, 78)); go.Font = new Font("Segoe UI", 11F, FontStyle.Bold); go.SetBounds(22, 194, 300, 42);
    Style(bureau, "Extraire sur le Bureau", Color.FromArgb(52, 70, 110)); bureau.SetBounds(332, 194, 206, 42);
    autre.Click += delegate {
      using (FolderBrowserDialog b = new FolderBrowserDialog()) { b.Description = "Choisis le dossier _forever_ de World of Warcraft"; if (b.ShowDialog(this) == DialogResult.OK) chemin.Text = Installeur.Corriger(b.SelectedPath); }
    };
    go.Click += delegate { Lancer(false); };
    bureau.Click += delegate { Lancer(true); };
    Controls.AddRange(new Control[] { t, l, chemin, autre, etat, barre, go, bureau });
  }
  static void Style(Button b, string s, Color c) { b.Text = s; b.BackColor = c; b.ForeColor = Color.White; b.FlatStyle = FlatStyle.Flat; b.FlatAppearance.BorderSize = 0; }
  void Dire(string s) { BeginInvoke((Action)delegate { etat.Text = s; }); }
  void Lancer(bool surBureau) {
    string c = Installeur.Corriger(chemin.Text);
    go.Enabled = bureau.Enabled = autre.Enabled = chemin.Enabled = false; etat.ForeColor = Color.White; barre.Visible = true;
    Thread th = new Thread((ThreadStart)delegate {
      string fin; bool ok = false;
      try {
        if (surBureau) {
          string d = Installeur.DossierLibre(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory));
          int k = Installeur.Deballer(d, Dire); ok = true;
          fin = "Extrait sur le Bureau (" + k + " fichiers vérifiés) : " + d + ". Copie ce dossier PokeFly2 dans Interface\\AddOns.";
          Process.Start("explorer.exe", "/select,\"" + d + "\"");
        } else {
        int n = Installeur.Installer(c, Dire); ok = true;
        fin = "Installé (" + n + " fichiers vérifiés). Quitte complètement WoW, relance-le, puis tape /pf2.";
        if (!File.Exists(Path.Combine(c, "Interface", "AddOns", "PokeFly", "PokeFly.toc"))) fin += " Sans l'addon PokeFly, l'ancien combat est utilisé.";
        }
      } catch (Exception e) { fin = "Erreur : " + e.Message; }
      BeginInvoke((Action)delegate { etat.Text = fin; etat.ForeColor = ok ? Color.FromArgb(120, 240, 150) : Color.FromArgb(255, 130, 120); barre.Visible = false; go.Enabled = bureau.Enabled = autre.Enabled = chemin.Enabled = true; if (ok && !surBureau) go.Text = "Réinstaller"; });
    });
    th.IsBackground = true; th.Start();
  }
}
