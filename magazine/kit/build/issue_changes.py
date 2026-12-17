"""Issue 134, V0.02: the client's changes (17 Dec 2026, "Changes in the Issue.docx" and "Text.docx")."""

# 5. articles removed to bring the issue to 52 pages
DROP = {'beststory', 'heart', 'inner', 'moment', 'destiny', 'newsletter', 'dua'}

# 4. note printed in place of one of the quotes
NOTE = 'With this issue, <em>Spirit of Islam</em> enters its 15<sup>th</sup> year of publication. We have devoted this issue to articles exploring the mission of <em>Al-Risala</em>. To make room for these articles, we have held some regular features such as the CPS Newsletter and Book Review. These features will return in the next issue.'

# 7. Towards Global Peace: Maulana's thoughts on peace, no other names
PEACE_TITLE = 'The Strength of Peace'
PEACE_BODY = ['A Hadith recorded in <em>Sahih Muslim</em> tells us: “God gives in response to gentleness what He does not give in response to harshness.”', 'This saying of the Prophet offers a profound principle for human life: peaceful methods are more effective than confrontational ones. It reminds us that gentleness is not a sign of weakness; rather, it is a source of strength that makes constructive action possible.', 'This principle is not something mysterious. It is a natural law that we can observe in everyday life. Harshness breeds resentment, while gentleness creates goodwill. Violence deepens hostility and widens divisions between people. It destroys lives, wastes resources and creates an atmosphere of fear and suspicion. In such an atmosphere, people become preoccupied with conflict and survival. Their energies are consumed by negative emotions, leaving little room for creative and constructive activities.', 'Peace, on the other hand, creates an entirely different atmosphere. It enables people to establish balanced relationships, develop mutual trust and work together despite their differences. When people feel secure, they can devote their time and resources to education, science, economic development and other worthwhile pursuits. Friendship can grow, cooperation becomes possible and new opportunities emerge. Peace thus creates an environment in which individuals and societies can make progress.', 'The greatest loss caused by conflict is not merely the destruction it brings; it is also the opportunities it takes away. Every confrontation diverts human energy from construction to destruction. Every prolonged dispute prevents people from making use of possibilities that could have improved their lives. Peace reverses this process. It opens doors, encourages fresh thinking and enables people to turn available opportunities into meaningful achievements.', 'This is why Islam attaches great importance to peace and reconciliation. It teaches its followers to avoid confrontation and adopt peaceful methods wherever possible. The Quran even directs believers to accept an offer of peace: “If they incline towards peace, you too incline towards it, and put your trust in God.” (8: 61)', 'Peace, therefore, is not simply the absence of war. It is a positive force that makes human development possible. The path of peace requires patience, restraint and a willingness to accommodate others. But its rewards are far greater than those of confrontation. Violence may appear to achieve immediate results, but only peace can create lasting opportunities for progress.']
PEACE_BLURB = 'Gentleness is not a sign of weakness; rather, it is a source of strength that makes constructive action possible.'


def apply(A):
    A = [a for a in A if a['id'] not in DROP]
    for a in A:
        if a['id'] == 'love':
            a['title'] = PEACE_TITLE
            a['body'] = [{'t': 'p', 'h': h} for h in PEACE_BODY]
            a['blurbs'] = [PEACE_BLURB]
            a['toc'] = PEACE_TITLE
        # 6. the two photos that were missing
        if a['id'] == 'interview':
            a['body'].insert(1, {'t': 'img', 'src': ['image8.jpg'], 'cls': 'person'})
        if a['id'] == 'tribute':
            a['body'].insert(len(a['body']) - 3, {'t': 'img', 'src': ['image1.jpeg'], 'cls': 'person'})
    return A
