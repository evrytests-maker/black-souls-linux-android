# Сохранения размещаются в отдельном writable-каталоге, а не среди ресурсов игры.
save_dir = ENV['BS_SAVE_DIR']
if (save_dir.nil? || save_dir.empty?) && defined?(System) && System.respond_to?(:data_directory)
  save_dir = File.join(System.data_directory, 'saves')
end
save_dir = 'saves' if save_dir.nil? || save_dir.empty?

begin
  save_dir = save_dir.dup.force_encoding(Encoding::UTF_8)
  path = save_dir.start_with?(File::SEPARATOR) ? File::SEPARATOR : ''
  save_dir.split(/[\\\/]+/).reject(&:empty?).each do |part|
    path = File.join(path, part)
    Dir.mkdir(path) unless File.directory?(path)
  end
  usable = File.writable?(save_dir)
rescue SystemCallError
  usable = false
end

if usable
  DataManager.singleton_class.class_eval do
    define_method(:make_filename) do |index|
      File.join(save_dir, format('Save%02d.rvdata2', index + 1))
    end

    define_method(:save_file_exists?) do
      Dir.children(save_dir).any? { |f| f =~ /\ASave\d+\.rvdata2\z/i }
    end
  end
end
