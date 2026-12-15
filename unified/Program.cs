using AutoMapper;
using AutoMapper.QueryableExtensions;
using Microsoft.Extensions.Logging.Abstractions;
using System.Runtime.Loader;
using System.Security.Cryptography;

var config = new MapperConfiguration(cfg =>
{
    cfg.CreateMap<Row, View>();
    cfg.CreateMap<Node, NodeView>().MaxDepth(2);
    cfg.CreateMap<Entry, EntryView>().Include<Special, SpecialView>().MaxDepth(2);
    cfg.CreateMap<Special, SpecialView>();
}, NullLoggerFactory.Instance);
config.AssertConfigurationIsValid();
config.CompileMappings();
var mapper = config.CreateMapper();
var row = new Row(7, "更新");
var view = new View();
if (mapper.Map(row, view) != view || view.Id != 7 || view.Name != row.Name)
    throw new Exception("原对象未更新");
var projected = new[] { row }.AsQueryable().ProjectTo<View>(config).Single();
if (projected.Id != 7 || projected.Name != row.Name)
    throw new Exception("投影值错误");
var node = new Node(1, new(2, new(3, null)));
if (mapper.Map<NodeView>(node) is not { Id: 1, Child: { Id: 2, Child: null } })
    throw new Exception("构造映射深度异常");
object entry = new Special { Id = 1, Child = new Special { Id = 2, Child = new Special { Id = 3 } } };
if (mapper.Map(entry, entry.GetType(), typeof(EntryView)) is not SpecialView
    { Id: 1, Child: SpecialView { Id: 2, Child: null } })
    throw new Exception("继承与运行时映射深度异常");
Check("AutoMapper", args[0]);
Console.WriteLine("更新、投影、构造、继承及运行时映射通过");

static void Check(string name, string expected)
{
    var assembly = AssemblyLoadContext.All.SelectMany(c => c.Assemblies).Single(a => a.GetName().Name == name);
    var hash = Convert.ToHexString(SHA256.HashData(File.ReadAllBytes(assembly.Location)));
    Console.WriteLine($"{assembly.FullName} {assembly.Location} {hash}");
    if (!string.Equals(expected, hash, StringComparison.OrdinalIgnoreCase))
        throw new Exception($"程序集与核准内容不符 {assembly.Location}");
}

record Row(int Id, string Name);
class View { public int Id { get; set; } public string Name { get; set; } }
record Node(int Id, Node Child);
record NodeView(int Id, NodeView Child);
class Entry { public int Id { get; set; } public Entry Child { get; set; } }
class Special : Entry { }
class EntryView { public int Id { get; set; } public EntryView Child { get; set; } }
class SpecialView : EntryView { }
