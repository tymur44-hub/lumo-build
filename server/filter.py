import osmium as o,sys
src=sys.argv[1]
with o.BackReferenceWriter('filtered.osm.pbf',src,overwrite=True) as writer:
 for obj in o.FileProcessor(src,o.osm.NODE|o.osm.WAY).with_filter(o.filter.TagFilter(('railway','rail'),('railway','station'),('railway','halt'))):
  writer.add(obj)
