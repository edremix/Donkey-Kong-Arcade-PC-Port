const fs=require('fs');
const Ajv=require('ajv');
const schema=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const manifest=JSON.parse(fs.readFileSync(require('path').join(__dirname,'../recomplauncher.json'),'utf8'));
const validate=new Ajv({strict:false}).compile(schema);
if(!validate(manifest)){console.error(validate.errors);process.exit(1);}
console.log('RecompLauncher schema validation passed');
