// What the app needs from Windows and Blood does not offer yet. The compiler that comes with every
// Windows builds it, so it keeps to C# 5.
//   helper ask <question>                       asks for a secret, hidden as it is typed; prints it
//   helper key-get|key-set|key-delete <name>    the Credential Manager; key-set takes the secret from VAULT_KEY
//   helper picture <from> <to> ...              the same as picture.swift
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

static class Helper
{
    static void Print(string text)
    {
        byte[] bytes = new UTF8Encoding(false).GetBytes(text);
        using (Stream o = Console.OpenStandardOutput()) o.Write(bytes, 0, bytes.Length);
    }

    [STAThread]
    static int Main(string[] a)
    {
        if (a.Length < 2) return 2;
        switch (a[0])
        {
            case "ask": return Ask(a[1]);
            case "key-get": return KeyGet(a[1]);
            case "key-set": return KeySet(a[1]);
            case "key-delete": return CredDelete(a[1], 1, 0) ? 0 : 1;
            case "picture": return Picture(a);
        }
        return 2;
    }

    static int Ask(string question)
    {
        Application.EnableVisualStyles();
        using (var f = new Form())
        {
            f.Text = "Vault Viewer";
            f.Font = SystemFonts.MessageBoxFont;
            f.AutoScaleMode = AutoScaleMode.Font;
            f.ClientSize = new Size(420, 130);
            f.FormBorderStyle = FormBorderStyle.FixedDialog;
            f.MaximizeBox = f.MinimizeBox = false;
            f.StartPosition = FormStartPosition.CenterScreen;
            f.TopMost = true;
            var label = new Label { Text = question, Left = 15, Top = 15, Width = 390, Height = 35 };
            var box = new TextBox { Left = 15, Top = 52, Width = 390, UseSystemPasswordChar = true, AccessibleName = question };
            var ok = new Button { Text = "확인", Left = 235, Top = 90, Width = 80, DialogResult = DialogResult.OK };
            var no = new Button { Text = "취소", Left = 325, Top = 90, Width = 80, DialogResult = DialogResult.Cancel };
            f.Controls.AddRange(new Control[] { label, box, ok, no });
            f.AcceptButton = ok;
            f.CancelButton = no;
            f.Shown += delegate { f.Activate(); box.Focus(); };
            if (f.ShowDialog() != DialogResult.OK) return 1;
            Print(box.Text);
            return 0;
        }
    }

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct Credential
    {
        public int Flags, Type;
        public string TargetName, Comment;
        public System.Runtime.InteropServices.ComTypes.FILETIME LastWritten;
        public int BlobSize;
        public IntPtr Blob;
        public int Persist, AttributeCount;
        public IntPtr Attributes;
        public string TargetAlias, UserName;
    }

    [DllImport("advapi32", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool CredWrite(ref Credential c, int flags);
    [DllImport("advapi32", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool CredRead(string name, int type, int flags, out IntPtr c);
    [DllImport("advapi32", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool CredDelete(string name, int type, int flags);
    [DllImport("advapi32")] static extern void CredFree(IntPtr c);

    static int KeyGet(string name)
    {
        IntPtr p;
        if (!CredRead(name, 1, 0, out p)) return 1;
        try
        {
            var c = (Credential)Marshal.PtrToStructure(p, typeof(Credential));
            var bytes = new byte[c.BlobSize];
            Marshal.Copy(c.Blob, bytes, 0, bytes.Length);
            Print(Encoding.UTF8.GetString(bytes));
            return 0;
        }
        finally { CredFree(p); }
    }

    static int KeySet(string name)
    {
        byte[] bytes = Encoding.UTF8.GetBytes(Environment.GetEnvironmentVariable("VAULT_KEY") ?? "");
        if (bytes.Length == 0) return 1;
        IntPtr blob = Marshal.AllocHGlobal(bytes.Length);
        try
        {
            Marshal.Copy(bytes, 0, blob, bytes.Length);
            // Kept on this computer, for this user.
            var c = new Credential { Type = 1, TargetName = name, BlobSize = bytes.Length, Blob = blob, Persist = 2, UserName = "Vault Viewer" };
            return CredWrite(ref c, 0) ? 0 : 1;
        }
        finally { Marshal.FreeHGlobal(blob); }
    }

    static int Picture(string[] a)
    {
        int side;
        if ((a.Length != 4 && a.Length != 7) || !int.TryParse(a[3], out side) || side <= 0) return 2;
        try
        {
            using (var image = new Bitmap(a[1]))
            {
                // Upright whichever way the camera was held.
                if (Array.IndexOf(image.PropertyIdList, 0x112) >= 0)
                {
                    var turns = new Dictionary<int, RotateFlipType> {
                        { 2, RotateFlipType.RotateNoneFlipX }, { 3, RotateFlipType.Rotate180FlipNone }, { 4, RotateFlipType.Rotate180FlipX },
                        { 5, RotateFlipType.Rotate90FlipX }, { 6, RotateFlipType.Rotate90FlipNone }, { 7, RotateFlipType.Rotate270FlipX },
                        { 8, RotateFlipType.Rotate270FlipNone } };
                    RotateFlipType turn;
                    if (turns.TryGetValue(BitConverter.ToUInt16(image.GetPropertyItem(0x112).Value, 0), out turn)) image.RotateFlip(turn);
                }
                float most = Math.Max(image.Width, image.Height);
                int wide = side, high = side;
                var from = new RectangleF(0, 0, image.Width, image.Height);
                if (a.Length == 4)
                {
                    float scale = Math.Min(1, side / most);
                    wide = Math.Max(1, (int)Math.Round(image.Width * scale));
                    high = Math.Max(1, (int)Math.Round(image.Height * scale));
                }
                else
                {
                    float x = float.Parse(a[4], CultureInfo.InvariantCulture), y = float.Parse(a[5], CultureInfo.InvariantCulture);
                    float size = float.Parse(a[6], CultureInfo.InvariantCulture) * most;
                    if (!(size > 0)) return 2;
                    from = new RectangleF(x * image.Width, y * image.Height, size, size);
                }
                using (var canvas = new Bitmap(wide, high, PixelFormat.Format32bppArgb))
                {
                    using (Graphics g = Graphics.FromImage(canvas))
                    {
                        g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                        g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                        using (var edge = new ImageAttributes())
                        {
                            // Otherwise the edge fades into the nothing around the picture. A part that
                            // reaches outside it is to show that nothing.
                            if (from.Left >= 0 && from.Top >= 0 && from.Right <= image.Width && from.Bottom <= image.Height) edge.SetWrapMode(WrapMode.TileFlipXY);
                            g.DrawImage(image, new Rectangle(0, 0, wide, high), from.X, from.Y, from.Width, from.Height, GraphicsUnit.Pixel, edge);
                        }
                    }
                    using (Bitmap done = a.Length == 4 ? (Bitmap)canvas.Clone() : Rounded(canvas, side / 5f)) Save(done, a[2]);
                }
                Print(wide + " " + high + "\n");
                return 0;
            }
        }
        // GDI+ reports a picture it cannot read as either of these.
        catch (Exception e)
        {
            if (!(e is ArgumentException || e is ExternalException || e is OutOfMemoryException || e is IOException)) throw;
            Print("이 그림은 읽을 수 없습니다.");
            return 1;
        }
    }

    static Bitmap Rounded(Bitmap from, float r)
    {
        int s = from.Width;
        var to = new Bitmap(s, s, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(to))
        using (var path = new GraphicsPath())
        using (var brush = new TextureBrush(from))
        {
            float d = r * 2;
            path.AddArc(0, 0, d, d, 180, 90);
            path.AddArc(s - d, 0, d, d, 270, 90);
            path.AddArc(s - d, s - d, d, d, 0, 90);
            path.AddArc(0, s - d, d, d, 90, 90);
            path.CloseFigure();
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.PixelOffsetMode = PixelOffsetMode.Half;
            g.FillPath(brush, path);
        }
        return to;
    }

    // As RGBA, where Windows keeps blue first.
    static void Save(Bitmap b, string file)
    {
        BitmapData d = b.LockBits(new Rectangle(0, 0, b.Width, b.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        var bytes = new byte[b.Width * b.Height * 4];
        Marshal.Copy(d.Scan0, bytes, 0, bytes.Length);
        b.UnlockBits(d);
        for (int i = 0; i < bytes.Length; i += 4) { byte blue = bytes[i]; bytes[i] = bytes[i + 2]; bytes[i + 2] = blue; }
        File.WriteAllBytes(file, bytes);
    }
}
