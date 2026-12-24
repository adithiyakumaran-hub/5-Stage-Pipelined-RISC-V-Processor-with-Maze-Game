"""Render the three game levels with their VGA footer for a visual preview."""
from PIL import Image
from doom_art import screen_color
from generate_doom_game import ROOT, make_maze
from generate_level_label import FONT, LABELS

def main():
    sheet=Image.new("RGB",(1920,480))
    for level,(seed,loops) in enumerate(((11,10),(27,4),(43,0)),1):
        grid,goal,_=make_maze(seed,loops)
        tiles=[v for row in grid for v in row]
        tiles[17]=2; tiles[goal]=3
        img=Image.new("RGB",(640,480)); pix=img.load()
        for y in range(480):
            for x in range(640):
                c=screen_color(x,y,tiles)
                pix[x,y]=(((c>>8)&15)*17,((c>>4)&15)*17,(c&15)*17)
        color=((85,255,119),(255,204,51),(255,68,51))[level-1]
        start=176 if level==2 else 200
        for ch,char in enumerate(LABELS[level-1]):
            for row,bits in enumerate(FONT[char]):
                for col,b in enumerate(bits):
                    if b=="1":
                        for dy in range(4):
                            for dx in range(4):
                                pix[start+ch*24+col*4+dx,444+row*4+dy]=color
        img.save(ROOT/f"output/images/doom_level_{level}.png")
        sheet.paste(img,((level-1)*640,0))
    sheet.save(ROOT/"output/images/doom_levels_preview.png")
if __name__=="__main__": main()

