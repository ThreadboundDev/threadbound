using System.Globalization;
using System.IO;
using System.Text.Json.Serialization;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;

namespace ThreadboundWorkspace;

internal sealed record ImageMark(int Number, double X, double Y, double Width, double Height, string Note)
{
    [JsonIgnore] public bool IsBox => Width > 0 && Height > 0;
    [JsonIgnore] public string Label => $"#{Number}  {(IsBox ? "Box" : "Pin")} · {Note}";
    [JsonIgnore] public string Location => IsBox ? $"{X:P0}, {Y:P0} · {Width:P0} × {Height:P0}" : $"{X:P0}, {Y:P0}";
}

internal sealed record ImageMarkup(string Source, string Hash)
{
    public IReadOnlyList<ImageMark> Marks { get; init; } = [];
    public string Export { get; init; } = "";
    public DateTimeOffset SavedAt { get; init; }
    public int Revision { get; init; }
    [JsonIgnore] public string Notes => string.Join("\n", Marks.Select(mark => $"#{mark.Number} ({mark.Location}) {mark.Note}"));
}

internal sealed class ImageMarkupWindow : Window
{
    private readonly ImageMarkup _markup;
    private readonly List<ImageMark> _marks;
    private readonly ListBox _list = new() { DisplayMemberPath = nameof(ImageMark.Label) };
    private readonly TextBox _note = new() { MaxLength = 300, AcceptsReturn = true, TextWrapping = TextWrapping.Wrap, MinHeight = 68 };
    private readonly TextBlock _status = new() { TextWrapping = TextWrapping.Wrap, Margin = new Thickness(0, 8, 0, 0) };
    private readonly MarkupSurface _surface;
    private bool _selecting;
    private int _nextNumber;

    public ImageMarkupWindow(Window owner, BitmapSource image, ImageMarkup markup, Action<ImageMarkup, Action<Stream>> save)
    {
        _markup = markup;
        _marks = markup.Marks.ToList();
        _nextNumber = _marks.Select(mark => mark.Number).DefaultIfEmpty(0).Max() + 1;
        _surface = new MarkupSurface(image, _marks);
        _surface.MarkPlaced += AddMark;

        Owner = owner;
        Icon = owner.Icon;
        Title = $"Mark up · {Path.GetFileName(markup.Source)}";
        Width = 1100;
        Height = 740;
        MinWidth = 760;
        MinHeight = 520;
        WindowStartupLocation = WindowStartupLocation.CenterOwner;
        Background = owner.Background;
        Foreground = owner.Foreground;
        FontFamily = owner.FontFamily;
        FontSize = owner.FontSize;
        UseLayoutRounding = true;
        AutomationProperties.SetName(_surface, "Image markup canvas");
        AutomationProperties.SetName(_list, "Image marks");
        AutomationProperties.SetName(_note, "Selected mark note");
        _list.Style = owner.TryFindResource(typeof(ListBox)) as Style;
        _note.Style = owner.TryFindResource(typeof(TextBox)) as Style;

        Button Button(string label, RoutedEventHandler click, bool primary = false)
        {
            var button = new Button { Content = label, Style = owner.TryFindResource(primary ? "Primary" : typeof(Button)) as Style };
            button.Click += click;
            return button;
        }

        var layout = new Grid { Margin = new Thickness(16) };
        layout.ColumnDefinitions.Add(new ColumnDefinition());
        layout.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(280) });
        var canvasPanel = new DockPanel { Margin = new Thickness(0, 0, 14, 0) };
        var toolbar = new WrapPanel();
        var pin = new RadioButton { Content = "Pin", Foreground = Foreground, IsChecked = true, Margin = new Thickness(0, 0, 17, 8) };
        var box = new RadioButton { Content = "Box", Foreground = Foreground, Margin = new Thickness(0, 0, 17, 8) };
        var instruction = new TextBlock { Text = "Click the image to place a pin." };
        pin.Checked += (_, _) => { _surface.DrawBox = false; instruction.Text = "Click the image to place a pin."; };
        box.Checked += (_, _) => { _surface.DrawBox = true; instruction.Text = "Drag over the image to draw a box."; };
        toolbar.Children.Add(pin);
        toolbar.Children.Add(box);
        toolbar.Children.Add(instruction);
        DockPanel.SetDock(toolbar, Dock.Top);
        canvasPanel.Children.Add(toolbar);
        canvasPanel.Children.Add(_surface);
        layout.Children.Add(canvasPanel);

        var sidebar = new DockPanel { LastChildFill = true };
        Grid.SetColumn(sidebar, 1);
        var heading = new TextBlock { Text = "Image notes", FontSize = 18, FontWeight = FontWeights.SemiBold, Margin = new Thickness(0, 0, 0, 8) };
        DockPanel.SetDock(heading, Dock.Top);
        sidebar.Children.Add(heading);
        var editing = new StackPanel { Margin = new Thickness(0, 12, 0, 0) };
        var noteLabel = new Label { Content = "Selected _mark note", Target = _note, Padding = new Thickness(0, 0, 0, 4), Foreground = Foreground };
        editing.Children.Add(noteLabel);
        editing.Children.Add(_note);
        editing.Children.Add(_status);
        var actions = new WrapPanel { Margin = new Thickness(0, 8, 0, 0) };
        actions.Children.Add(Button("Remove mark", (_, _) => RemoveMark()));
        actions.Children.Add(Button("Cancel", (_, _) => { DialogResult = false; }));
        actions.Children.Add(Button("Save markup", (_, _) =>
        {
            try
            {
                save(_markup with { Marks = _marks.ToArray() }, _surface.Export);
                DialogResult = true;
            }
            catch (Exception error) when (error is ArgumentException or IOException or UnauthorizedAccessException)
            { _status.Text = error.Message; }
        }, primary: true));
        editing.Children.Add(actions);
        DockPanel.SetDock(editing, Dock.Bottom);
        sidebar.Children.Add(editing);
        sidebar.Children.Add(_list);
        layout.Children.Add(sidebar);
        Content = layout;

        _list.SelectionChanged += (_, _) => SelectMark();
        _note.TextChanged += (_, _) =>
        {
            var index = _list.SelectedIndex;
            if (_selecting || index < 0) return;
            _marks[index] = _marks[index] with { Note = _note.Text };
            _selecting = true;
            _list.Items[index] = _marks[index];
            _list.SelectedIndex = index;
            _selecting = false;
        };
        foreach (var mark in _marks) _list.Items.Add(mark);
        _list.SelectedIndex = _marks.Count - 1;
        SelectMark();
    }

    private void SelectMark()
    {
        if (_selecting) return;
        var mark = _list.SelectedItem as ImageMark;
        _selecting = true;
        _surface.SelectedNumber = mark?.Number;
        _surface.InvalidateVisual();
        _note.IsEnabled = mark is not null;
        _note.Text = mark?.Note ?? "";
        _selecting = false;
    }

    private void AddMark(Rect area)
    {
        if (_marks.Count >= 40)
        {
            _status.Text = "Remove a mark before adding more than 40.";
            return;
        }
        var mark = new ImageMark(_nextNumber++, area.X, area.Y, area.Width, area.Height, "");
        _marks.Add(mark);
        _list.Items.Add(mark);
        _list.SelectedIndex = _list.Items.Count - 1;
        _status.Text = "";
        _note.Focus();
    }

    private void RemoveMark()
    {
        var index = _list.SelectedIndex;
        if (index < 0) return;
        _marks.RemoveAt(index);
        _list.Items.RemoveAt(index);
        _list.SelectedIndex = Math.Min(index, _marks.Count - 1);
        SelectMark();
    }
}

internal sealed class MarkupSurface(BitmapSource image, IReadOnlyList<ImageMark> marks) : FrameworkElement
{
    private static readonly Brush CanvasFill = new SolidColorBrush(Color.FromRgb(15, 17, 24));
    private static readonly Brush Gold = new SolidColorBrush(Color.FromRgb(255, 209, 128));
    private static readonly Typeface LabelTypeface = new(new FontFamily("Segoe UI"), FontStyles.Normal, FontWeights.Bold, FontStretches.Normal);
    private Point? _start;
    private Rect _draft;

    public bool DrawBox { get; set; }
    public int? SelectedNumber { get; set; }
    public event Action<Rect>? MarkPlaced;

    private Rect ImageBounds
    {
        get
        {
            var scale = Math.Min(ActualWidth / image.PixelWidth, ActualHeight / image.PixelHeight);
            var width = image.PixelWidth * scale;
            var height = image.PixelHeight * scale;
            return new Rect((ActualWidth - width) / 2, (ActualHeight - height) / 2, width, height);
        }
    }

    protected override void OnRender(DrawingContext drawing)
    {
        drawing.DrawRectangle(CanvasFill, null, new Rect(RenderSize));
        DrawImage(drawing, ImageBounds, 1, SelectedNumber, VisualTreeHelper.GetDpi(this).PixelsPerDip);
        if (_start is not null)
            drawing.DrawRectangle(null, new Pen(Gold, 2) { DashStyle = DashStyles.Dash }, _draft);
    }

    protected override void OnMouseLeftButtonDown(MouseButtonEventArgs e)
    {
        var point = e.GetPosition(this);
        if (!ImageBounds.Contains(point) || ImageBounds.Width == 0 || ImageBounds.Height == 0) return;
        e.Handled = true;
        if (!DrawBox)
        {
            var normal = Normalize(point);
            MarkPlaced?.Invoke(new Rect(normal, new Size(0, 0)));
            return;
        }
        _start = point;
        _draft = new Rect(point, point);
        CaptureMouse();
    }

    protected override void OnMouseMove(MouseEventArgs e)
    {
        if (_start is not { } start) return;
        _draft = Rect.Intersect(new Rect(start, e.GetPosition(this)), ImageBounds);
        InvalidateVisual();
    }

    protected override void OnMouseLeftButtonUp(MouseButtonEventArgs e)
    {
        if (_start is not { } start) return;
        var end = e.GetPosition(this);
        _start = null;
        ReleaseMouseCapture();
        if (Math.Abs(start.X - end.X) >= 5 && Math.Abs(start.Y - end.Y) >= 5)
            MarkPlaced?.Invoke(new Rect(Normalize(start), Normalize(end)));
        InvalidateVisual();
    }

    protected override void OnLostMouseCapture(MouseEventArgs e)
    {
        _start = null;
        InvalidateVisual();
    }

    private Point Normalize(Point point)
    {
        var bounds = ImageBounds;
        return new Point(Math.Clamp((point.X - bounds.X) / bounds.Width, 0, 1),
            Math.Clamp((point.Y - bounds.Y) / bounds.Height, 0, 1));
    }

    private void DrawImage(DrawingContext drawing, Rect bounds, double scale, int? selected, double pixelsPerDip)
    {
        if (bounds.Width <= 0 || bounds.Height <= 0) return;
        drawing.DrawImage(image, bounds);
        drawing.PushClip(new RectangleGeometry(bounds));
        foreach (var mark in marks)
        {
            var color = mark.Number == selected ? Brushes.White : Gold;
            var x = bounds.X + mark.X * bounds.Width;
            var y = bounds.Y + mark.Y * bounds.Height;
            if (mark.IsBox)
            {
                var rectangle = new Rect(x, y, mark.Width * bounds.Width, mark.Height * bounds.Height);
                drawing.DrawRectangle(null, new Pen(Brushes.Black, 5 * scale), rectangle);
                drawing.DrawRectangle(null, new Pen(color, 2.5 * scale), rectangle);
            }
            var radius = Math.Min(13 * scale, Math.Min(bounds.Width, bounds.Height) * 0.45);
            var center = new Point(Math.Clamp(x, bounds.Left + radius, bounds.Right - radius),
                Math.Clamp(y, bounds.Top + radius, bounds.Bottom - radius));
            drawing.DrawEllipse(color, new Pen(Brushes.Black, 2 * scale), center, radius, radius);
            var label = new FormattedText(mark.Number.ToString(CultureInfo.InvariantCulture), CultureInfo.InvariantCulture,
                FlowDirection.LeftToRight, LabelTypeface, radius * 0.93, Brushes.Black, pixelsPerDip);
            drawing.DrawText(label, new Point(center.X - label.Width / 2, center.Y - label.Height / 2));
        }
        drawing.Pop();
    }

    public void Export(Stream stream)
    {
        var ratio = Math.Min(1, 2560d / Math.Max(image.PixelWidth, image.PixelHeight));
        var width = Math.Max(1, (int)Math.Round(image.PixelWidth * ratio));
        var height = Math.Max(1, (int)Math.Round(image.PixelHeight * ratio));
        var visual = new DrawingVisual();
        using (var drawing = visual.RenderOpen())
            DrawImage(drawing, new Rect(0, 0, width, height), Math.Clamp(Math.Min(width, height) / 550d, 0.3, 3), null, 1);
        var bitmap = new RenderTargetBitmap(width, height, 96, 96, PixelFormats.Pbgra32);
        bitmap.Render(visual);
        var png = new PngBitmapEncoder();
        png.Frames.Add(BitmapFrame.Create(bitmap));
        png.Save(stream);
    }
}
