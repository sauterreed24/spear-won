import glob
head = open('src/00-head.html').read()
js = '\n'.join(open(f).read() for f in sorted(glob.glob('src/*.js')))
def page(three, test=False):
    return (head + f'<script src="{three}"></script>\n<script>\n(() => {{\n"use strict";\n'
            + js + (('\n' + '\n'.join(open(f).read() for f in sorted(glob.glob('test/*.js'))) + '\nwindow.__T = c => eval(c);') if test else '') + '\n})();\n</script>\n</body>\n</html>\n')
open('dist/classic/index.html','w').write(page('https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js'))
open('dist/classic/test.html','w').write(page('../../node_modules/three/build/three.min.js', True))
print('ok', len(page('x'))//1024, 'KB')
