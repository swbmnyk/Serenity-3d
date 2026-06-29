const fs = require('fs');
const path = require('path');

function walkDir(dir, callback) {
  fs.readdirSync(dir).forEach(f => {
    let dirPath = path.join(dir, f);
    let isDirectory = fs.statSync(dirPath).isDirectory();
    isDirectory ? walkDir(dirPath, callback) : callback(path.join(dir, f));
  });
}

const libDir = path.join(__dirname, 'lib');

walkDir(libDir, (filePath) => {
  if (filePath.endsWith('.dart') && !filePath.includes('api_client.dart')) {
    let content = fs.readFileSync(filePath, 'utf-8');

    if (/http\.(get|post|put|delete)/.test(content)) {

      content = content.replace(/http\.get\(/g, 'ApiClient.get(');
      content = content.replace(/http\.post\(/g, 'ApiClient.post(');
      content = content.replace(/http\.put\(/g, 'ApiClient.put(');
      content = content.replace(/http\.delete\(/g, 'ApiClient.delete(');

      const fromDir = path.dirname(filePath);
      const toFile = path.join(libDir, 'utils', 'api_client.dart');
      let relativePath = path.relative(fromDir, toFile).replace(/\\/g, '/');
      if (!relativePath.startsWith('.')) {
        relativePath = './' + relativePath;
      }

      const importStatement = `import '${relativePath}';\n`;
      if (!content.includes('api_client.dart')) {
        content = importStatement + content;
      }

      fs.writeFileSync(filePath, content, 'utf-8');
      console.log('Updated: ' + filePath);
    }
  }
});
console.log('Refactoring complete.');
